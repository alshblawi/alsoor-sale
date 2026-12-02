-- Administrator lookup and verification by the existing user number.
-- Not deployed. Does not create verification requests, identity documents,
-- or approvals. An already verified account is left unchanged.
-- A pending request is approved only when it already has the documents the
-- existing review function requires. An incomplete request stays pending.

create or replace function private.parse_user_number(p_query text)
returns bigint
language plpgsql
immutable
set search_path = ''
as $$
declare
  v_digits text := btrim(coalesce(p_query, ''));
  v_number bigint;
begin
  if v_digits !~ '^[0-9]+$' or char_length(v_digits) > 19 then
    return null;
  end if;
  v_digits := ltrim(v_digits, '0');
  if v_digits = '' then
    return null;
  end if;
  begin
    v_number := v_digits::bigint;
  exception
    when numeric_value_out_of_range then
      return null;
  end;
  if v_number <= 0 then
    return null;
  end if;
  return v_number;
end
$$;

revoke all on function private.parse_user_number(text)
  from public, anon, authenticated;

create or replace function public.admin_lookup_user_by_number(p_query text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_number bigint := private.parse_user_number(p_query);
  v_row public.profiles;
  v_count integer;
begin
  perform private.assert_admin();
  if v_number is null then
    return null;
  end if;
  select * into v_row
  from public.profiles
  where user_number = v_number;
  if not found then
    return null;
  end if;
  select count(*)::integer into v_count
  from public.listings
  where owner_id = v_row.id;
  return jsonb_build_object(
    'id', v_row.id,
    'display_name', v_row.display_name,
    'user_number', v_row.user_number,
    'avatar_path', v_row.avatar_path,
    'created_at', v_row.created_at,
    'is_verified', v_row.is_verified,
    'account_type', v_row.account_type,
    'status', v_row.status,
    'listing_count', v_count
  );
end
$$;

revoke all on function public.admin_lookup_user_by_number(text)
  from public, anon, authenticated;
grant execute on function public.admin_lookup_user_by_number(text)
  to authenticated;

create or replace function public.admin_user_listings(
  p_user_id uuid,
  p_query text,
  p_limit integer default 20,
  p_offset integer default 0
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_number bigint := private.parse_user_number(p_query);
  v_limit integer := least(greatest(coalesce(p_limit, 20), 1), 40);
  v_offset integer := greatest(coalesce(p_offset, 0), 0);
  v_total integer := 0;
  v_rows jsonb := '[]'::jsonb;
begin
  perform private.assert_admin();
  if p_user_id is null or v_number is null then
    return jsonb_build_object('total', 0, 'listings', '[]'::jsonb);
  end if;
  if not exists (
    select 1
    from public.profiles
    where id = p_user_id
      and user_number = v_number
  ) then
    return jsonb_build_object('total', 0, 'listings', '[]'::jsonb);
  end if;
  select count(*)::integer into v_total
  from public.listings
  where owner_id = p_user_id;
  select coalesce(jsonb_agg(to_jsonb(picked) order by picked.created_at desc, picked.id), '[]'::jsonb)
    into v_rows
  from (
    select
      listing.id,
      listing.listing_number,
      listing.title,
      listing.price_kwd,
      coalesce(listing.published_at, listing.created_at) as published_at,
      listing.created_at,
      listing.status,
      (
        select media.storage_path
        from public.listing_media media
        where media.listing_id = listing.id
          and media.media_type = 'image'
        order by media.position
        limit 1
      ) as image_path
    from public.listings listing
    where listing.owner_id = p_user_id
    order by listing.created_at desc, listing.id
    limit v_limit
    offset v_offset
  ) as picked;
  return jsonb_build_object('total', v_total, 'listings', v_rows);
end
$$;

revoke all on function public.admin_user_listings(uuid, text, integer, integer)
  from public, anon, authenticated;
grant execute on function public.admin_user_listings(uuid, text, integer, integer)
  to authenticated;

create or replace function public.admin_verify_account_by_number(
  p_user_id uuid,
  p_query text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_admin uuid;
  v_number bigint := private.parse_user_number(p_query);
  v_profile public.profiles;
  v_request uuid;
begin
  v_admin := private.assert_admin();
  if p_user_id is null or v_number is null then
    raise exception 'profile_not_found' using errcode = 'P0002';
  end if;
  select * into v_profile
  from public.profiles
  where id = p_user_id
    and user_number = v_number
  for update;
  if not found then
    raise exception 'profile_not_found' using errcode = 'P0002';
  end if;
  if v_profile.is_verified then
    return jsonb_build_object('is_verified', true, 'already_verified', true);
  end if;
  if v_profile.status <> 'active' then
    raise exception 'profile_not_eligible' using errcode = '23514';
  end if;

  if to_regclass('public.verification_requests') is not null then
    select request.id into v_request
    from public.verification_requests request
    where request.user_id = p_user_id
      and request.status = 'pending'
      and request.archived_at is null
      and request.submitted_at is not null
      and request.identity_path is not null
      and request.selfie_path is not null
      and (
        v_profile.account_type <> 'company'
        or (
          request.license_path is not null
          and request.license_number is not null
        )
      )
    order by request.submitted_at
    limit 1
    for update;
  end if;

  if v_request is not null
    and to_regprocedure('public.admin_review_verification_request(uuid,text,text)') is not null
  then
    perform public.admin_review_verification_request(v_request, 'approved', null);
  else
    perform public.admin_set_profile_verification(p_user_id, true);
  end if;

  perform private.record_moderation_action(
    null,
    'profile_verified_by_number',
    'profile',
    p_user_id,
    null,
    jsonb_build_object(
      'user_number', v_number,
      'admin_id', v_admin,
      'source', 'admin_user_number'
    )
  );
  return jsonb_build_object('is_verified', true, 'already_verified', false);
end
$$;

revoke all on function public.admin_verify_account_by_number(uuid, text)
  from public, anon, authenticated;
grant execute on function public.admin_verify_account_by_number(uuid, text)
  to authenticated;
