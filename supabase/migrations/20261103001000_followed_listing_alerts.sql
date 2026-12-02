-- Notify followers when a listing becomes publicly active.
-- Drafts, edits, and listings that are not active do not notify.
-- Apply this file in the Supabase SQL editor. Do not deploy it from the app.

create function private.notify_listing_followers(p_listing public.listings)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid;
  v_company_owner uuid;
begin
  if p_listing.id is null
     or p_listing.status is distinct from 'active'
     or p_listing.expires_at is null
     or p_listing.expires_at <= now() then
    return;
  end if;

  if p_listing.company_id is not null then
    select c.owner_id into v_company_owner
    from public.companies c
    where c.id = p_listing.company_id;
  end if;

  for v_user in
    select f.follower_id
    from public.follows f
    where (
        (p_listing.company_id is null and f.followed_user_id = p_listing.owner_id)
        or (p_listing.company_id is not null and f.followed_company_id = p_listing.company_id)
      )
      and f.follower_id is distinct from p_listing.owner_id
      and f.follower_id is distinct from v_company_owner
      and private.is_active_user(f.follower_id)
      and not exists (
        select 1 from public.user_blocks b
        where (b.blocker_id = f.follower_id and b.blocked_id in (p_listing.owner_id, v_company_owner))
           or (b.blocked_id = f.follower_id and b.blocker_id in (p_listing.owner_id, v_company_owner))
      )
    order by f.follower_id
  loop
    perform private.notify(
      v_user,
      'followed_seller_listing',
      'New listing from a seller you follow',
      'إعلان جديد من بائع تتابعه',
      p_listing.title,
      p_listing.title,
      jsonb_build_object('listing_id', p_listing.id),
      'listing',
      p_listing.id,
      'followed_listing:' || p_listing.id::text
    );
  end loop;
end
$$;

revoke all on function private.notify_listing_followers(public.listings) from public, anon, authenticated;

-- Fires only when status changes into active. Edits that keep the same status
-- do not mention a transition, so they do not notify.
create function private.listings_notify_followers()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'UPDATE'
     and new.status = 'active'
     and old.status is distinct from 'active'
     and new.expires_at is not null
     and new.expires_at > now() then
    perform private.notify_listing_followers(new);
  end if;
  return null;
end
$$;

revoke all on function private.listings_notify_followers() from public, anon, authenticated;

create trigger listings_notify_followers
  after update of status on public.listings
  for each row execute function private.listings_notify_followers();

-- The scheduled outbox still covers saved searches and price drops. Follower
-- alerts use the same function, so a later pass cannot bypass a block or
-- send a second notice for the same follower and listing.
create or replace function private.process_event_outbox(p_batch integer default 200)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_event private.event_outbox;
  v_listing public.listings;
  v_user uuid;
  v_search public.saved_searches;
  v_processed integer := 0;
begin
  for v_event in
    select * from private.event_outbox
    where processed_at is null and attempts < 5
    order by created_at
    limit p_batch
    for update skip locked
  loop
    begin
      select * into v_listing from public.listings where id = v_event.aggregate_id;

      if v_event.event_type = 'listing.price_dropped' and found
         and v_listing.status in ('active', 'reserved') and v_listing.expires_at > now() then
        for v_user in
          select f.user_id from public.favorites f where f.listing_id = v_listing.id limit 5000
        loop
          perform private.notify(v_user, 'favorite_price_drop',
            'Price dropped on a saved listing', 'انخفض سعر إعلان في المفضلة',
            v_listing.title, v_listing.title,
            jsonb_build_object('listing_id', v_listing.id,
                               'old_price_kwd', v_event.payload -> 'old_price_kwd',
                               'new_price_kwd', v_event.payload -> 'new_price_kwd'),
            'listing', v_listing.id,
            'price_drop:' || v_listing.id::text || ':' || coalesce(v_event.payload ->> 'new_price_kwd', ''));
        end loop;

      elsif v_event.event_type = 'listing.published' and found
            and v_listing.status = 'active' and v_listing.expires_at > now() then
        perform private.notify_listing_followers(v_listing);

        for v_search in
          select s.* from public.saved_searches s
          where s.notify_new_listings
            and (not (s.filters ? 'country_id') or s.filters ->> 'country_id' = v_listing.country_id::text)
          limit 20000
        loop
          if private.listing_matches_saved_search(v_listing, v_search) then
            perform private.notify(v_search.user_id, 'saved_search_match',
              'New listing matches your saved search', 'إعلان جديد يطابق بحثك المحفوظ',
              v_listing.title, v_listing.title,
              jsonb_build_object('listing_id', v_listing.id, 'saved_search_id', v_search.id),
              'listing', v_listing.id,
              'saved_search:' || v_search.id::text || ':' || v_listing.id::text);
            update public.saved_searches set last_notified_at = now() where id = v_search.id;
          end if;
        end loop;
      end if;

      update private.event_outbox
      set processed_at = now(), attempts = attempts + 1, last_error = null
      where id = v_event.id;
      v_processed := v_processed + 1;
    exception when others then
      update private.event_outbox
      set attempts = attempts + 1, last_error = left(sqlerrm, 2000)
      where id = v_event.id;
    end;
  end loop;
  return v_processed;
end
$$;

-- Profile and company rows carry follower_count. Realtime delivers those
-- updates to anyone who can already read the public row.
do $$
declare
  v_table text;
begin
  if not exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    raise notice 'supabase_realtime publication not found; skipping Realtime setup.';
    return;
  end if;
  foreach v_table in array array['profiles', 'companies'] loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = v_table
    ) then
      execute format('alter publication supabase_realtime add table public.%I', v_table);
    end if;
  end loop;
end
$$;
