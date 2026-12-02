-- Individual verification stays server-side. An administrator sets
-- profiles.is_verified through private.assert_admin(). Company verification
-- remains public.admin_set_company_verification. No document column is added.
--
-- Saved-search price alerts reuse the listing.price_dropped outbox event.
-- The listing update itself only records the price change, as it already does.

create function public.admin_set_profile_verification(
  p_user_id uuid,
  p_verified boolean
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.assert_admin();
  if not exists (select 1 from public.profiles where id = p_user_id) then
    raise exception 'profile_not_found' using errcode = 'P0002';
  end if;
  update public.profiles
  set is_verified = p_verified
  where id = p_user_id
    and (not p_verified or status = 'active');
  if not found then
    raise exception 'profile_not_eligible' using errcode = '23514';
  end if;
  perform private.record_moderation_action(
    null,
    case when p_verified then 'profile_verified' else 'profile_unverified' end,
    'profile',
    p_user_id,
    null
  );
end
$$;

revoke all on function public.admin_set_profile_verification(uuid, boolean)
  from public, anon, authenticated;
grant execute on function public.admin_set_profile_verification(uuid, boolean)
  to authenticated;

-- Same outbox processor as 20261103001000, plus saved-search price alerts.
-- A person who already receives favorite_price_drop is not notified again.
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

        for v_search in
          select s.* from public.saved_searches s
          where s.notify_new_listings
            and (not (s.filters ? 'country_id') or s.filters ->> 'country_id' = v_listing.country_id::text)
            and not exists (
              select 1 from public.favorites f
              where f.user_id = s.user_id and f.listing_id = v_listing.id
            )
          limit 20000
        loop
          if private.listing_matches_saved_search(v_listing, v_search) then
            perform private.notify(v_search.user_id, 'saved_search_match',
              'Price dropped on a saved search', 'انخفض سعر إعلان في بحث محفوظ',
              v_listing.title, v_listing.title,
              jsonb_build_object('listing_id', v_listing.id,
                                 'saved_search_id', v_search.id,
                                 'old_price_kwd', v_event.payload -> 'old_price_kwd',
                                 'new_price_kwd', v_event.payload -> 'new_price_kwd'),
              'listing', v_listing.id,
              'saved_search_price:' || v_search.id::text || ':' || v_listing.id::text
                || ':' || coalesce(v_event.payload ->> 'new_price_kwd', ''));
            update public.saved_searches set last_notified_at = now() where id = v_search.id;
          end if;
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
