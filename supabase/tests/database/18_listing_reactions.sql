-- Listing reactions are separate from seller reviews.
begin;

select tests.set_id('sam', tests.create_user('sam@example.com', 'Sam'));
select tests.set_id('bea', tests.create_user('bea@example.com', 'Bea'));
select tests.set_id('oscar', tests.create_user('oscar@example.com', 'Oscar'));
select tests.set_id('listing', tests.create_live_listing(tests.id('sam'), 'Desk lamp', 'electronics', null, 20));

select tests.login(tests.id('bea'));
set role authenticated;
select tests.lives(
  $$ insert into public.listing_reactions (listing_id, reaction) values (tests.id('listing'), 'up') $$,
  'a buyer can add a thumbs-up'
);
select tests.throws(
  $$ insert into public.listing_reactions (listing_id, reaction) values (tests.id('listing'), 'down') $$,
  'a new reaction can only be a like',
  '23514',
  'like_only'
);
select tests.throws(
  $$ update public.listing_reactions set reaction = 'down' where listing_id = tests.id('listing') $$,
  'a like cannot be changed',
  '42501'
);
reset role;
select tests.eq(
  (select reaction_up_count from public.listing_stats where listing_id = tests.id('listing')),
  1::bigint,
  'the like remains after a rejected change'
);
select tests.eq(
  (select reaction_down_count from public.listing_stats where listing_id = tests.id('listing')),
  0::bigint,
  'a rejected dislike does not increment the down count'
);

select tests.login(tests.id('sam'));
set role authenticated;
select tests.throws(
  $$ insert into public.listing_reactions (listing_id, reaction) values (tests.id('listing'), 'up') $$,
  'owners cannot react to their own listing',
  '23514',
  'cannot_react_to_own_listing'
);
select tests.eq(
  (select count(*)::integer from public.listing_reactions),
  0,
  'another user cannot read someone else''s reaction'
);
select tests.eq(
  (select reaction_up_count from public.listing_stats where listing_id = tests.id('listing')),
  1::bigint,
  'the owner can read the stored reaction counts'
);
reset role;

select tests.login(tests.id('oscar'));
set role authenticated;
select tests.lives(
  $$ insert into public.listing_reactions (listing_id, reaction) values (tests.id('listing'), 'up') $$,
  'a second buyer can react'
);
select tests.throws(
  $$ delete from public.listing_reactions where listing_id = tests.id('listing') and user_id = tests.id('bea') $$,
  'a user cannot remove someone else''s like',
  '42501'
);
select tests.throws(
  $$ delete from public.listing_reactions where listing_id = tests.id('listing') $$,
  'a buyer cannot remove their own like',
  '42501'
);
reset role;
select tests.eq(
  (select reaction_up_count from public.listing_stats where listing_id = tests.id('listing')),
  2::bigint,
  'rejected removals leave both likes in place'
);
select tests.eq(
  (select reaction_down_count from public.listing_stats where listing_id = tests.id('listing')),
  0::bigint,
  'rejected removals do not create a dislike'
);

set role anon;
select tests.throws(
  $$ insert into public.listing_reactions (listing_id, reaction) values (tests.id('listing'), 'up') $$,
  'anonymous visitors cannot react',
  '42501'
);
reset role;

select tests.eq(
  (select count(*)::integer from public.reviews),
  0,
  'listing reactions do not create seller reviews'
);

update public.listing_stats
  set reaction_up_count = 0
  where listing_id = tests.id('listing');
select tests.throws(
  $$ select private.listing_reactions_apply(tests.id('listing'), 'up', -1) $$,
  'a reaction decrement cannot drive a count below zero',
  '23514'
);
select tests.eq(
  (select reaction_up_count from public.listing_stats where listing_id = tests.id('listing')),
  0::bigint,
  'a rejected decrement leaves the zero count in place'
);
update public.listing_stats
  set reaction_up_count = 2
  where listing_id = tests.id('listing');

update public.listing_stats
  set view_count = 4, contact_count = 3, favorite_count = 2, share_count = 1
  where listing_id = tests.id('listing');
select tests.login(tests.id('oscar'));
set role authenticated;
select tests.throws(
  $$ insert into public.listing_reactions (listing_id, reaction) values (tests.id('listing'), 'up') $$,
  'a buyer cannot add a second like',
  '23505'
);
select tests.throws(
  $$ insert into public.listing_reactions (listing_id, user_id, reaction)
     values (tests.id('listing'), tests.id('sam'), 'down') $$,
  'a signed-in user cannot choose another user id',
  '42501'
);
reset role;
select tests.eq(
  (select view_count::text || ',' || contact_count::text || ',' || favorite_count::text || ',' || share_count::text
     from public.listing_stats where listing_id = tests.id('listing')),
  '4,3,2,1',
  'reactions leave the existing listing counters unchanged'
);
select tests.eq(
  (select reaction_up_count from public.listing_stats where listing_id = tests.id('listing')),
  2::bigint,
  'a rejected second like leaves both likes in place'
);

select tests.lives(
  $$ delete from auth.users where id = tests.id('oscar') $$,
  'deleting a buyer removes that buyer''s reaction'
);
select tests.eq(
  (select reaction_up_count from public.listing_stats where listing_id = tests.id('listing')),
  1::bigint,
  'deleting a buyer decrements only that buyer''s like'
);
select tests.eq(
  (select view_count::text || ',' || contact_count::text || ',' || favorite_count::text || ','
          || share_count::text || ',' || reaction_down_count::text
     from public.listing_stats where listing_id = tests.id('listing')),
  '4,3,2,1,0',
  'deleting a buyer leaves every other statistic unchanged'
);

select tests.set_id('other', tests.create_live_listing(tests.id('sam'), 'Second lamp'));
update public.listings set expires_at = now() - interval '1 minute' where id = tests.id('other');
select tests.login(tests.id('bea'));
set role authenticated;
select tests.throws(
  $$ insert into public.listing_reactions (listing_id, reaction) values (tests.id('other'), 'up') $$,
  'an expired listing cannot receive a reaction',
  'PT404',
  'listing_not_found'
);
reset role;

select tests.login_service();
set role service_role;
select tests.throws(
  $$ insert into public.listing_reactions (listing_id, user_id, reaction)
     values (tests.id('listing'), tests.id('bea'), 'down') $$,
  'the service role cannot forge a reaction user',
  '42501'
);
reset role;

select tests.ok(
  not has_function_privilege('authenticated', 'private.listing_reactions_apply(uuid,text,integer)', 'execute')
  and not has_function_privilege('authenticated', 'private.listing_reactions_validate()', 'execute')
  and not has_function_privilege('anon', 'private.listing_reactions_after_write()', 'execute')
  and not has_function_privilege('service_role', 'private.listing_reactions_apply(uuid,text,integer)', 'execute'),
  'reaction trigger functions are not executable by client or service roles'
);
select tests.ok(
  not has_column_privilege('authenticated', 'public.listing_reactions', 'user_id', 'insert')
  and not has_column_privilege('authenticated', 'public.listing_reactions', 'user_id', 'update')
  and not has_column_privilege('authenticated', 'public.listing_reactions', 'listing_id', 'update')
  and not has_table_privilege('service_role', 'public.listing_reactions', 'insert')
  and not has_table_privilege('service_role', 'public.listing_reactions', 'update')
  and not has_table_privilege('service_role', 'public.listing_reactions', 'delete')
  and not has_table_privilege('anon', 'public.listing_reactions', 'select'),
  'reaction identity columns and service-role writes are closed'
);

select tests.lives(
  $$ delete from public.listings where id = tests.id('listing') $$,
  'a listing with reactions can be deleted'
);
select tests.eq(
  (select count(*)::integer from public.listing_reactions where listing_id = tests.id('listing')),
  0,
  'deleting a listing removes its reactions'
);
select tests.eq(
  (select count(*)::integer from public.listing_stats where listing_id = tests.id('listing')),
  0,
  'deleting a listing removes its statistics'
);
select tests.lives(
  $$ delete from auth.users where id = tests.id('sam') $$,
  'deleting a seller account removes listings that received reactions'
);

select tests.finish();
rollback;
