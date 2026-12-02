-- Not applied. Do not run the generator against production from this file.
--
-- Replaces the deployed simulated-listing functions so each call fills one
-- active leaf subcategory up to 600, in batches of 100. The existing
-- listings table, origin flag, and slot index stay. No second catalog is
-- created.
--
-- App Attest challenges can be issued and consumed only by service_role.
-- The Edge Function stamps flutter only after it has verified an attestation.
-- Client metadata is not an input to these functions.

create table if not exists private.app_attest_challenges (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  challenge text not null check (challenge ~ '^[0-9a-f]{64}$'),
  expires_at timestamptz not null,
  used_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists app_attest_challenges_user_idx
  on private.app_attest_challenges (user_id, created_at desc);

create table if not exists private.app_attest_keys (
  key_id text primary key check (char_length(key_id) between 8 and 256),
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at timestamptz not null default now()
);

revoke all on private.app_attest_challenges, private.app_attest_keys
  from public, anon, authenticated;

create or replace function private.simulated_leaf(p_slug text)
returns table (
  id uuid,
  slug text,
  name_ar text,
  name_en text,
  root_slug text
)
language sql
stable
security definer
set search_path = ''
as $$
  with recursive roots as (
    select category.id, category.slug as root_slug
    from public.categories category
    where category.parent_id is null
    union all
    select child.id, roots.root_slug
    from public.categories child
    join roots on child.parent_id = roots.id
  )
  select category.id, category.slug, category.name_ar, category.name_en, roots.root_slug
  from public.categories category
  join roots on roots.id = category.id
  where category.slug = p_slug
    and category.parent_id is not null
    and category.is_active
    and roots.root_slug in (
      'vehicles', 'real-estate', 'electronics', 'contracting', 'services',
      'camping', 'sports', 'animals', 'fashion-family', 'gifts', 'furniture',
      'jobs', 'education', 'miscellaneous'
    )
    and not exists (
      select 1
      from public.categories grandchild
      where grandchild.parent_id = category.id
        and grandchild.is_active
    );
$$;

revoke all on function private.simulated_leaf(text) from public, anon, authenticated;

create or replace function public.admin_generate_simulated_listings(p_category text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_leaf record;
  v_country uuid;
  v_index integer;
  v_created integer := 0;
  v_total integer;
  v_copy record;
  v_title text;
  v_description text;
  v_attributes jsonb;
  v_batch integer := 100;
begin
  perform private.assert_admin();
  select * into v_leaf from private.simulated_leaf(p_category);
  if not found then
    raise exception 'invalid_category' using errcode = '22023';
  end if;
  select country.id into v_country
  from public.countries country
  where country.code = 'KW'
  limit 1;
  if v_country is null then
    raise exception 'country_required' using errcode = '23514';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('simulated-listing:' || v_leaf.slug, 0));
  perform set_config('alsoor.skip_listing_rate_limit', 'on', true);
  perform set_config('statement_timeout', '55000', true);
  v_attributes := private.sample_listing_attributes(v_leaf.id);
  insert into public.listings (
    owner_id, category_id, country_id, title, description, price_kwd,
    condition, attributes, status, published_at, ranked_at, expires_at,
    contact_phone, contact_phone_published, listing_origin, in_app_chat,
    sample_category, sample_index
  )
  select
    v_uid,
    v_leaf.id,
    v_country,
    left(btrim(v_leaf.name_ar || ' — ' || regexp_replace(copy.title, '^نموذج توضيحي — ', '')), 120),
    left(v_leaf.name_ar || '. ' || copy.description, 5000),
    copy.price_kwd,
    'not_applicable',
    v_attributes,
    'active',
    now(),
    now(),
    now() + private.listing_duration(),
    null,
    false,
    'simulated',
    false,
    v_leaf.slug,
    missing.index
  from (
    select sample.index
    from generate_series(1, 600) sample(index)
    where not exists (
      select 1 from public.listings existing
      where existing.listing_origin = 'simulated'
        and existing.sample_category = v_leaf.slug
        and existing.sample_index = sample.index
    )
    order by sample.index
    limit v_batch
  ) missing
  cross join lateral private.sample_listing_text(v_leaf.root_slug, missing.index) copy;
  get diagnostics v_created = row_count;
  select count(*) into v_total
  from public.listings listing
  where listing.listing_origin = 'simulated'
    and listing.sample_category = v_leaf.slug;
  perform private.log_admin_action(
    'simulated_listings.generate', 'listing', null,
    jsonb_build_object(
      'category', v_leaf.slug,
      'root', v_leaf.root_slug,
      'created', v_created,
      'total', v_total
    ));
  return jsonb_build_object(
    'created', v_created,
    'total', v_total,
    'remaining', greatest(600 - v_total, 0)
  );
end
$$;

revoke all on function public.admin_generate_simulated_listings(text)
  from public, anon, authenticated;
grant execute on function public.admin_generate_simulated_listings(text) to authenticated;

create or replace function public.admin_simulated_listing_counts()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
begin
  perform private.assert_admin();
  return jsonb_build_object(
    'pool_ready', exists (
      select 1 from private.authorized_contact_numbers pool
      where pool.owner_user_id = v_uid
    ),
    'target', 600,
    'total', (
      select count(*) from public.listings listing
      where listing.listing_origin = 'simulated'
    ),
    'categories', (
      with recursive roots as (
        select category.id, category.slug as root_slug, category.sort_order as root_order
        from public.categories category
        where category.parent_id is null
        union all
        select child.id, roots.root_slug, roots.root_order
        from public.categories child
        join roots on child.parent_id = roots.id
      )
      select coalesce(jsonb_agg(jsonb_build_object(
        'slug', category.slug,
        'name_ar', category.name_ar,
        'name_en', category.name_en,
        'parent_slug', roots.root_slug,
        'count', coalesce(sample.n, 0),
        'target', 600
      ) order by roots.root_order, category.sort_order, category.slug), '[]'::jsonb)
      from public.categories category
      join roots on roots.id = category.id
      left join (
        select sample_category, count(*) as n
        from public.listings
        where listing_origin = 'simulated'
        group by sample_category
      ) sample on sample.sample_category = category.slug
      where category.parent_id is not null
        and category.is_active
        and roots.root_slug in (
          'vehicles', 'real-estate', 'electronics', 'contracting', 'services',
          'camping', 'sports', 'animals', 'fashion-family', 'gifts', 'furniture',
          'jobs', 'education', 'miscellaneous'
        )
        and not exists (
          select 1 from public.categories grandchild
          where grandchild.parent_id = category.id
            and grandchild.is_active
        )
    )
  );
end
$$;

revoke all on function public.admin_simulated_listing_counts() from public, anon, authenticated;
grant execute on function public.admin_simulated_listing_counts() to authenticated;

create or replace function public.admin_simulated_listings(
  p_category text,
  p_query text,
  p_limit integer,
  p_offset integer
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_limit integer := least(greatest(coalesce(p_limit, 50), 1), 100);
  v_offset integer := greatest(coalesce(p_offset, 0), 0);
  v_query text := btrim(coalesce(p_query, ''));
  v_like text;
  v_total integer;
  v_rows jsonb;
begin
  perform private.assert_admin();
  if p_category is not null and p_category <> '' and not exists (
    select 1 from private.simulated_leaf(p_category)
  ) then
    raise exception 'invalid_category' using errcode = '22023';
  end if;
  v_like := '%' || replace(replace(replace(v_query, '\', '\\'), '%', '\%'), '_', '\_') || '%';
  select count(*) into v_total
  from public.listings listing
  where listing.listing_origin = 'simulated'
    and (p_category is null or p_category = '' or listing.sample_category = p_category)
    and (v_query = '' or listing.title ilike v_like escape '\');
  select coalesce(jsonb_agg(row_to_json(picked)::jsonb), '[]'::jsonb) into v_rows
  from (
    select listing.id, listing.title, listing.price_kwd, listing.sample_category,
           listing.sample_index, listing.in_app_chat,
           exists (
             select 1 from public.listing_media media
             where media.listing_id = listing.id
           ) as has_media
    from public.listings listing
    where listing.listing_origin = 'simulated'
      and (p_category is null or p_category = '' or listing.sample_category = p_category)
      and (v_query = '' or listing.title ilike v_like escape '\')
    order by listing.sample_category, listing.sample_index, listing.id
    limit v_limit
    offset v_offset
  ) picked;
  return jsonb_build_object('total', v_total, 'rows', v_rows);
end
$$;

revoke all on function public.admin_simulated_listings(text, text, integer, integer)
  from public, anon, authenticated;
grant execute on function public.admin_simulated_listings(text, text, integer, integer)
  to authenticated;

create or replace function public.admin_delete_all_simulated_listings(p_category text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
  v_deleted integer := 0;
  v_remaining integer;
begin
  perform private.assert_admin();
  if p_category is not null and p_category <> '' and not exists (
    select 1 from private.simulated_leaf(p_category)
  ) then
    raise exception 'invalid_category' using errcode = '22023';
  end if;
  perform set_config('statement_timeout', '55000', true);
  for v_id in
    select listing.id
    from public.listings listing
    where listing.listing_origin = 'simulated'
      and (p_category is null or p_category = '' or listing.sample_category = p_category)
    order by listing.sample_index, listing.id
    limit 100
    for update
  loop
    perform private.purge_listing(v_id);
    v_deleted := v_deleted + 1;
  end loop;
  select count(*) into v_remaining
  from public.listings listing
  where listing.listing_origin = 'simulated'
    and (p_category is null or p_category = '' or listing.sample_category = p_category);
  perform private.log_admin_action(
    'simulated_listings.delete_all', 'listing', null,
    jsonb_build_object('category', p_category, 'deleted', v_deleted, 'remaining', v_remaining));
  return jsonb_build_object('deleted', v_deleted, 'remaining', v_remaining);
end
$$;

revoke all on function public.admin_delete_all_simulated_listings(text)
  from public, anon, authenticated;
grant execute on function public.admin_delete_all_simulated_listings(text) to authenticated;

create or replace function public.issue_signup_attest_challenge(p_user uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
  v_challenge text;
begin
  if p_user is null then
    raise exception 'invalid_user' using errcode = '22023';
  end if;
  if not exists (select 1 from auth.users account where account.id = p_user) then
    raise exception 'invalid_user' using errcode = '22023';
  end if;
  v_challenge := encode(extensions.gen_random_bytes(32), 'hex');
  insert into private.app_attest_challenges (user_id, challenge, expires_at)
  values (p_user, v_challenge, now() + interval '5 minutes')
  returning id into v_id;
  return jsonb_build_object('id', v_id, 'challenge', v_challenge);
end
$$;

create or replace function public.consume_signup_attest_challenge(
  p_user uuid,
  p_challenge_id uuid
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  update private.app_attest_challenges
  set used_at = now()
  where id = p_challenge_id
    and user_id = p_user
    and used_at is null
    and expires_at > now();
  return found;
end
$$;

create or replace function public.bind_signup_attest_key(p_user uuid, p_key_id text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_owner uuid;
begin
  if p_user is null or p_key_id is null or char_length(p_key_id) < 8 then
    raise exception 'invalid_user' using errcode = '22023';
  end if;
  insert into private.app_attest_keys (key_id, user_id)
  values (p_key_id, p_user)
  on conflict (key_id) do nothing;
  if found then
    return 'bound';
  end if;
  select key.user_id into v_owner
  from private.app_attest_keys key
  where key.key_id = p_key_id;
  if v_owner is distinct from p_user then
    return 'other_user';
  end if;
  return 'same_user';
end
$$;

revoke all on function public.issue_signup_attest_challenge(uuid),
  public.consume_signup_attest_challenge(uuid, uuid),
  public.bind_signup_attest_key(uuid, text)
  from public, anon, authenticated;
grant execute on function public.issue_signup_attest_challenge(uuid),
  public.consume_signup_attest_challenge(uuid, uuid),
  public.bind_signup_attest_key(uuid, text)
  to service_role;
