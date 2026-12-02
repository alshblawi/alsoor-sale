-- One direct thread per user pair. Existing listing threads fold in
-- without deleting messages or attachment files.
begin;

select tests.set_id('ada', tests.create_user('ada@example.com', 'Ada'));
select tests.set_id('nora', tests.create_user('nora@example.com', 'Nora'));
select tests.set_id('owner', tests.create_user('owner@example.com', 'Owner'));
select tests.set_id('agent', tests.create_user('agent@example.com', 'Agent'));
select tests.set_id('bike', tests.create_live_listing(tests.id('nora'), 'Bike'));
select tests.set_id('lamp', tests.create_live_listing(tests.id('nora'), 'Lamp'));
select tests.set_id('co', tests.create_approved_company(tests.id('owner'), 'pair-co'));
insert into public.company_members (company_id, user_id, role, permissions, status, joined_at)
values (
  tests.id('co'), tests.id('agent'), 'employee',
  array['view_chats', 'reply_chats']::public.company_permission[], 'active', now()
);
select tests.set_id('sofa', tests.create_live_listing(tests.id('agent'), 'Sofa', 'furniture', tests.id('co')));
select tests.set_id('desk', tests.create_live_listing(tests.id('agent'), 'Desk', 'furniture', tests.id('co')));

-- Old rows: one direct thread plus a thread per listing.
with c as (
  insert into public.conversations (buyer_id, seller_id)
  values (tests.id('ada'), tests.id('nora'))
  returning id
) select tests.set_id('direct', id) from c;
with c as (
  insert into public.conversations (listing_id, buyer_id, seller_id)
  values (tests.id('bike'), tests.id('ada'), tests.id('nora'))
  returning id
) select tests.set_id('bike_chat', id) from c;
with c as (
  insert into public.conversations (listing_id, buyer_id, seller_id)
  values (tests.id('lamp'), tests.id('nora'), tests.id('ada'))
  returning id
) select tests.set_id('lamp_chat', id) from c;
insert into public.conversation_participants (conversation_id, user_id, role, last_read_at) values
  (tests.id('direct'), tests.id('ada'), 'buyer', now() - interval '2 hours'),
  (tests.id('direct'), tests.id('nora'), 'seller', now() - interval '30 minutes'),
  (tests.id('bike_chat'), tests.id('ada'), 'buyer', null),
  (tests.id('bike_chat'), tests.id('nora'), 'seller', null);
with m as (
  insert into public.messages (conversation_id, sender_id, body, created_at)
  values (tests.id('direct'), tests.id('ada'), 'Hello from the direct chat', now() - interval '2 hours')
  returning id
) select tests.set_id('old', id) from m;
with m as (
  insert into public.messages (conversation_id, sender_id, body, created_at)
  values (tests.id('bike_chat'), tests.id('ada'), 'Is the bike available?', now() - interval '1 minute')
  returning id
) select tests.set_id('fresh', id) from m;
with m as (
  insert into public.messages (conversation_id, sender_id, body, created_at)
  values (tests.id('lamp_chat'), tests.id('nora'), 'The lamp is sold', now() - interval '1 hour')
  returning id
) select tests.set_id('lamp_msg', id) from m;
select tests.put_object('chat-attachments', tests.id('bike_chat') || '/' || tests.id('ada') || '/bike.jpg');
insert into public.message_attachments (message_id, conversation_id, uploader_id, kind, storage_path, mime_type)
values (
  tests.id('fresh'), tests.id('bike_chat'), tests.id('ada'), 'image',
  tests.id('bike_chat') || '/' || tests.id('ada') || '/bike.jpg', 'image/jpeg'
);
insert into public.notifications (
  user_id, type, title_en, title_ar, entity_type, entity_id, data
) values (
  tests.id('nora'), 'chat_message', 'New message', 'رسالة جديدة',
  'conversation', tests.id('bike_chat'),
  jsonb_build_object('conversation_id', tests.id('bike_chat'))
);

select private.merge_duplicate_direct_conversations();

select tests.eq((select count(*)::integer from public.messages where conversation_id = tests.id('direct')), 3,
  'listing messages move into the direct conversation');
select tests.eq((select count(*)::integer from public.messages where id in (tests.id('old'), tests.id('fresh'), tests.id('lamp_msg'))), 3,
  'folding does not delete message rows');
select tests.eq((select body from public.messages where id = tests.id('lamp_msg')), 'The lamp is sold',
  'moved message text is unchanged');
select tests.eq((select conversation_id from public.message_attachments where message_id = tests.id('fresh')), tests.id('bike_chat'),
  'attachment rows keep the storage conversation');
select tests.eq((select storage_path from public.message_attachments where message_id = tests.id('fresh')),
  tests.id('bike_chat') || '/' || tests.id('ada') || '/bike.jpg',
  'attachment files stay at their original path');
select tests.eq((select merged_into from public.conversations where id = tests.id('bike_chat')), tests.id('direct'),
  'the listing thread points at the surviving conversation');
select tests.eq((select merged_into from public.conversations where id = tests.id('lamp_chat')), tests.id('direct'),
  'the reversed listing thread points at the same conversation');
select tests.eq((select listing_id from public.conversations where id = tests.id('direct')), null,
  'the surviving conversation is the direct thread');
select tests.eq((select last_message_at is null from public.conversations where id = tests.id('bike_chat')), true,
  'a folded thread leaves the inbox');
select tests.eq((select count(*)::integer from public.notifications
  where user_id = tests.id('nora') and entity_type = 'conversation'
    and entity_id is distinct from tests.id('direct')), 0,
  'notification links follow the surviving conversation');
select tests.eq((select count(*)::integer from public.notifications
  where user_id = tests.id('nora') and entity_type = 'conversation'
    and data ->> 'conversation_id' is distinct from tests.id('direct')::text), 0,
  'notification payload follows the surviving conversation');
select tests.eq((select last_read_at = now() - interval '30 minutes' from public.conversation_participants
  where conversation_id = tests.id('direct') and user_id = tests.id('nora')), true,
  'the later read watermark is kept');

select tests.login(tests.id('nora'));
set role authenticated;
select tests.eq((select unread_count from public.list_my_conversations() where conversation_id = tests.id('direct')), 1,
  'a message newer than the read watermark stays unread');
select tests.eq((select count(*)::integer from public.list_my_conversations()), 1,
  'the inbox shows one conversation for the pair');
select tests.eq((select count(*)::integer from storage.objects where bucket_id = 'chat-attachments'), 1,
  'the other person can still read the folded attachment');
reset role;

select tests.login(tests.id('ada'));
set role authenticated;
select tests.eq((public.start_conversation(tests.id('lamp'))).listing_id, tests.id('lamp'),
  'opening a listing starts a conversation for that listing');
select tests.eq((public.start_conversation(tests.id('lamp'))).id,
  (public.start_conversation(tests.id('lamp'))).id,
  'opening the same listing returns the same conversation');
select tests.eq((public.start_direct_conversation(tests.id('nora'), null)).id, tests.id('direct'),
  'the profile chat returns the same conversation');
select tests.eq((select count(*)::integer from public.conversations
  where merged_into is null and listing_id = tests.id('lamp') and buyer_id = tests.id('ada')), 1,
  'repeated opens do not create another conversation for the same listing');
reset role;

select tests.throws($$
  insert into public.conversations (buyer_id, seller_id)
  values (tests.id('nora'), tests.id('ada'))
$$, 'a reversed pair cannot insert a second direct conversation', '23505');

-- Company listing threads fold into the one buyer/company conversation.
with c as (
  insert into public.conversations (listing_id, buyer_id, seller_id, company_id)
  values (tests.id('sofa'), tests.id('ada'), tests.id('owner'), tests.id('co'))
  returning id
) select tests.set_id('sofa_chat', id) from c;
with c as (
  insert into public.conversations (listing_id, buyer_id, seller_id, company_id)
  values (tests.id('desk'), tests.id('ada'), tests.id('agent'), tests.id('co'))
  returning id
) select tests.set_id('desk_chat', id) from c;
insert into public.messages (conversation_id, sender_id, body) values
  (tests.id('sofa_chat'), tests.id('ada'), 'Is the sofa available?'),
  (tests.id('desk_chat'), tests.id('ada'), 'And the desk?');
select private.merge_duplicate_direct_conversations();
select tests.eq((select count(*)::integer from public.messages
  where conversation_id = (
    select coalesce(conversation.merged_into, conversation.id)
    from public.conversations conversation
    where conversation.id = tests.id('desk_chat')
  )), 2,
  'company listing messages share one conversation');
select tests.eq((select count(*)::integer from public.conversation_participants
  where conversation_id = (select id from public.conversations
    where buyer_id = tests.id('ada') and company_id = tests.id('co') and merged_into is null and listing_id is null)
    and user_id <> tests.id('ada')), 0,
  'folding a company chat does not add the owner or staff');

select tests.login(tests.id('ada'));
set role authenticated;
select tests.eq((public.start_conversation(tests.id('sofa'))).listing_id, tests.id('sofa'),
  'a company listing opens its own conversation');
select tests.eq((public.start_conversation(tests.id('sofa'))).id,
  (public.start_conversation(tests.id('sofa'))).id,
  'the same company listing returns the same conversation');
select tests.eq((public.start_direct_conversation(tests.id('nora'), null)).id, tests.id('direct'),
  'the company thread does not replace the user thread');
reset role;

select tests.finish();
rollback;
