-- Listing thumbs-up and thumbs-down reactions.
--
-- These are not seller ratings. `public.reviews` and `profiles.rating_avg`
-- stay untouched. One authenticated user can hold one reaction per listing,
-- can change it, or can remove it. The owner of the listing cannot react.
-- Counts live on `listing_stats` so a listing read does not scan the reaction
-- rows.
--
-- Apply after 20261101000600_listings.sql. Rollback before any reaction rows
-- exist: drop the triggers and functions, drop public.listing_reactions, then
-- drop the two listing_stats columns. After rows exist, aggregate the table
-- back onto listing_stats before dropping it. Do not deploy this file from
-- the app.

alter table public.listing_stats
  add column reaction_up_count bigint not null default 0 check (reaction_up_count >= 0),
  add column reaction_down_count bigint not null default 0 check (reaction_down_count >= 0);

create table public.listing_reactions (
  listing_id uuid not null references public.listings (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  reaction text not null check (reaction in ('up', 'down')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (listing_id, user_id)
);

create index listing_reactions_user_idx on public.listing_reactions (user_id, listing_id);

comment on table public.listing_reactions is
  'One thumbs-up or thumbs-down per user per listing. Not a seller review.';

create function private.listing_reactions_apply(
  p_listing_id uuid,
  p_reaction text,
  p_delta integer
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_reaction not in ('up', 'down') or p_delta = 0 then
    return;
  end if;

  -- A removed reaction must not recreate listing_stats. Listing deletion
  -- cascades to stats first, and an insert here would fail the listing
  -- foreign key or leave a new stats row behind. The check constraints
  -- reject a count below zero instead of clamping one into place.
  if p_delta < 0 then
    update public.listing_stats
      set reaction_up_count = reaction_up_count
            + case when p_reaction = 'up' then p_delta else 0 end,
          reaction_down_count = reaction_down_count
            + case when p_reaction = 'down' then p_delta else 0 end,
          updated_at = now()
    where listing_id = p_listing_id;
    return;
  end if;

  insert into public.listing_stats as stats (
    listing_id,
    reaction_up_count,
    reaction_down_count
  )
  values (
    p_listing_id,
    case when p_reaction = 'up' then p_delta else 0 end,
    case when p_reaction = 'down' then p_delta else 0 end
  )
  on conflict (listing_id) do update
    set reaction_up_count = stats.reaction_up_count
          + case when p_reaction = 'up' then p_delta else 0 end,
        reaction_down_count = stats.reaction_down_count
          + case when p_reaction = 'down' then p_delta else 0 end,
        updated_at = now();
end
$$;

create function private.listing_reactions_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_owner uuid;
  v_live boolean;
begin
  -- Runs after set_user_id_from_auth() for client roles. A service-role
  -- or owner session does not get that rewrite, so a missing or different
  -- user id is rejected here as well.
  if new.user_id is distinct from (select auth.uid()) then
    raise exception 'reaction_user_mismatch' using errcode = '42501';
  end if;

  select l.owner_id,
         (l.status in ('active', 'reserved') and l.expires_at > now())
    into v_owner, v_live
  from public.listings l
  where l.id = new.listing_id;

  if not found or (tg_op = 'INSERT' and not v_live) then
    raise exception 'listing_not_found' using errcode = 'PT404';
  end if;
  if v_owner = new.user_id then
    raise exception 'cannot_react_to_own_listing' using errcode = '23514';
  end if;
  return new;
end
$$;

create function private.listing_reactions_lock_identity()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.listing_id is distinct from old.listing_id
     or new.user_id is distinct from old.user_id then
    raise exception 'reaction_identity_locked' using errcode = '23514';
  end if;
  return new;
end
$$;

create function private.listing_reactions_after_write()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    perform private.listing_reactions_apply(new.listing_id, new.reaction, 1);
  elsif tg_op = 'DELETE' then
    perform private.listing_reactions_apply(old.listing_id, old.reaction, -1);
  elsif old.reaction is distinct from new.reaction then
    perform private.listing_reactions_apply(old.listing_id, old.reaction, -1);
    perform private.listing_reactions_apply(new.listing_id, new.reaction, 1);
  end if;
  return null;
end
$$;

create trigger listing_reactions_10_set_owner
  before insert on public.listing_reactions
  for each row execute function private.set_user_id_from_auth();

create trigger listing_reactions_20_validate
  before insert or update on public.listing_reactions
  for each row execute function private.listing_reactions_validate();

create trigger listing_reactions_30_lock_identity
  before update on public.listing_reactions
  for each row execute function private.listing_reactions_lock_identity();

create trigger listing_reactions_40_updated_at
  before update on public.listing_reactions
  for each row execute function private.set_updated_at();

create trigger listing_reactions_after_write
  after insert or update or delete on public.listing_reactions
  for each row execute function private.listing_reactions_after_write();

alter table public.listing_reactions enable row level security;

revoke all on public.listing_reactions from anon, authenticated, service_role;
grant select on public.listing_reactions to service_role;
grant select, delete on public.listing_reactions to authenticated;
grant insert (listing_id, reaction) on public.listing_reactions to authenticated;
grant update (reaction) on public.listing_reactions to authenticated;

create policy "users read own listing reactions"
  on public.listing_reactions for select
  to authenticated
  using (user_id = (select auth.uid()));

create policy "users add listing reactions"
  on public.listing_reactions for insert
  to authenticated
  with check (user_id = (select auth.uid()));

create policy "users change own listing reactions"
  on public.listing_reactions for update
  to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy "users remove own listing reactions"
  on public.listing_reactions for delete
  to authenticated
  using (user_id = (select auth.uid()));

revoke all on function private.listing_reactions_apply(uuid, text, integer)
  from public, anon, authenticated, service_role;
revoke all on function private.listing_reactions_validate()
  from public, anon, authenticated, service_role;
revoke all on function private.listing_reactions_lock_identity()
  from public, anon, authenticated, service_role;
revoke all on function private.listing_reactions_after_write()
  from public, anon, authenticated, service_role;
