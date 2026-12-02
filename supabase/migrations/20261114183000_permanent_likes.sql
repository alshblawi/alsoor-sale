-- A like is permanent. One authenticated user may insert one 'up' row per
-- listing and cannot update or delete it.
--
-- Existing rows are kept, including historical 'down' reactions. New inserts
-- must be 'up'. Listing and profile deletion still cascade, because those
-- deletes run as the table owner rather than as the signed-in role.
-- Favorites are a different table and are not changed.
--
-- Rollback before relying on the new client: restore
-- private.listing_reactions_validate() from 20261103180000_listing_reactions.sql,
-- drop private.listing_reactions_block_delete(), and restore the update and
-- delete grants and policies from that file. Do not run this file from the app.

create or replace function private.listing_reactions_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_owner uuid;
  v_live boolean;
begin
  if tg_op = 'UPDATE' then
    raise exception 'like_is_permanent' using errcode = '42501';
  end if;

  if new.user_id is distinct from (select auth.uid()) then
    raise exception 'reaction_user_mismatch' using errcode = '42501';
  end if;

  if new.reaction is distinct from 'up' then
    raise exception 'like_only' using errcode = '23514';
  end if;

  select l.owner_id,
         (l.status in ('active', 'reserved') and l.expires_at > now())
    into v_owner, v_live
  from public.listings l
  where l.id = new.listing_id;

  if not found or not v_live then
    raise exception 'listing_not_found' using errcode = 'PT404';
  end if;
  if v_owner = new.user_id then
    raise exception 'cannot_react_to_own_listing' using errcode = '23514';
  end if;
  return new;
end
$$;

create or replace function private.listing_reactions_block_delete()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if current_user in ('anon', 'authenticated') then
    raise exception 'like_is_permanent' using errcode = '42501';
  end if;
  return old;
end
$$;

drop trigger if exists listing_reactions_block_delete on public.listing_reactions;

create trigger listing_reactions_block_delete
  before delete on public.listing_reactions
  for each row execute function private.listing_reactions_block_delete();

revoke update, delete on public.listing_reactions from authenticated, anon;

drop policy if exists "users change own listing reactions" on public.listing_reactions;
drop policy if exists "users remove own listing reactions" on public.listing_reactions;

revoke all on function private.listing_reactions_validate()
  from public, anon, authenticated, service_role;
revoke all on function private.listing_reactions_block_delete()
  from public, anon, authenticated, service_role;
