-- Support inbox that does not depend on embedding profiles.
--
-- support_tickets.user_id is not null, so a PostgREST embed of profiles is an
-- inner join. A profile row the caller cannot read drops the ticket even when
-- the ticket and its messages are stored. These functions return the ticket
-- to its owner or an administrator, and to nobody else.
--
-- Apply before the next iOS build. The app falls back to a direct select if
-- this file is not applied yet, but opening a ticket is only atomic here.

create or replace function public.open_support_ticket(p_subject text, p_body text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_id uuid;
  v_subject text := btrim(coalesce(p_subject, ''));
  v_body text := btrim(coalesce(p_body, ''));
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;
  if char_length(v_subject) < 3 or char_length(v_subject) > 150
     or char_length(v_body) < 1 or char_length(v_body) > 5000 then
    raise exception 'invalid_support_ticket' using errcode = '22023';
  end if;

  insert into public.support_tickets (user_id, subject, category)
  values (v_uid, v_subject, 'technical')
  returning id into v_id;

  insert into public.support_messages (ticket_id, author_id, body, is_staff)
  values (v_id, v_uid, v_body, false);

  return v_id;
end
$$;

create or replace function public.list_support_tickets(
  p_query text default '',
  p_status text default null
)
returns table (
  id uuid,
  subject text,
  status text,
  category text,
  updated_at timestamptz,
  created_at timestamptz,
  requester_name text
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_admin boolean := private.is_admin();
  v_query text := replace(replace(btrim(coalesce(p_query, '')), '%', ''), '_', '');
  v_status text := nullif(btrim(coalesce(p_status, '')), '');
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;

  return query
  select
    t.id,
    t.subject,
    t.status::text,
    t.category::text,
    t.updated_at,
    t.created_at,
    p.display_name
  from public.support_tickets t
  left join public.profiles p on p.id = t.user_id
  where (t.user_id = v_uid or v_admin)
    and (v_status is null or t.status::text = v_status)
    and (v_query = '' or t.subject ilike '%' || v_query || '%')
  order by t.updated_at desc
  limit 40;
end
$$;

create or replace function public.support_thread(p_ticket_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_admin boolean := private.is_admin();
  v_ticket public.support_tickets;
  v_name text;
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;

  select * into v_ticket from public.support_tickets t where t.id = p_ticket_id;
  if not found or (v_ticket.user_id is distinct from v_uid and not v_admin) then
    raise exception 'ticket_not_found' using errcode = 'PT404';
  end if;

  select p.display_name into v_name
  from public.profiles p
  where p.id = v_ticket.user_id;

  return jsonb_build_object(
    'ticket', jsonb_build_object(
      'id', v_ticket.id,
      'subject', v_ticket.subject,
      'status', v_ticket.status,
      'category', v_ticket.category,
      'requester_name', v_name
    ),
    'messages', coalesce((
      select jsonb_agg(
        jsonb_build_object(
          'id', m.id,
          'body', m.body,
          'is_staff', m.is_staff,
          'author_id', m.author_id,
          'created_at', m.created_at
        )
        order by m.created_at
      )
      from public.support_messages m
      where m.ticket_id = v_ticket.id
    ), '[]'::jsonb)
  );
end
$$;

revoke all on function public.open_support_ticket(text, text) from public, anon, authenticated;
revoke all on function public.list_support_tickets(text, text) from public, anon, authenticated;
revoke all on function public.support_thread(uuid) from public, anon, authenticated;

grant execute on function public.open_support_ticket(text, text) to authenticated, service_role;
grant execute on function public.list_support_tickets(text, text) to authenticated, service_role;
grant execute on function public.support_thread(uuid) to authenticated, service_role;
