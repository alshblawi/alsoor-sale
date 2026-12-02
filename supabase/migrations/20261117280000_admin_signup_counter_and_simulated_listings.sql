-- Not applied to production from this change.
-- Do not call the generator against production until an administrator asks.
--
-- The signup counter starts at an administrative baseline of 267037. It is
-- not a verified-user count. A row is added only when a new Auth user is
-- stamped flutter in raw_app_meta_data by service_role and that user's email
-- later becomes confirmed. raw_user_meta_data.signup_channel is client
-- writable and is ignored. Website, unknown, existing, failed, and repeated
-- confirmations do not move the counter.
--
-- Simulated listings are text-only samples owned by the administrator. They
-- are labeled as samples, have no media, cannot start an in-app chat, and
-- can be deleted only through the functions below.

create table private.signup_origins (
  user_id uuid primary key references auth.users (id) on delete cascade,
  channel text not null check (channel in ('flutter', 'website', 'unknown')),
  created_at timestamptz not null default now()
);

create table private.flutter_verified_signups (
  user_id uuid primary key references auth.users (id) on delete cascade,
  counted_at timestamptz not null default now()
);

create table private.registration_counter (
  id boolean primary key default true check (id),
  baseline bigint not null default 267037 check (baseline = 267037),
  flutter_verified bigint not null default 0 check (flutter_verified >= 0)
);

insert into private.registration_counter (id) values (true);

create table private.authorized_contact_numbers (
  phone text primary key check (
    phone ~ '^\+(965[0-9]{8}|966[0-9]{9}|971[0-9]{9}|974[0-9]{8}|973[0-9]{8}|968[0-9]{8})$'
  ),
  owner_user_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now()
);

revoke all on private.signup_origins, private.flutter_verified_signups,
  private.registration_counter, private.authorized_contact_numbers
  from public, anon, authenticated;

create function private.count_flutter_verification(p_user uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_channel text;
begin
  select origin.channel into v_channel
  from private.signup_origins origin
  where origin.user_id = p_user;
  if v_channel is distinct from 'flutter' then
    return;
  end if;
  insert into private.flutter_verified_signups (user_id)
  values (p_user)
  on conflict (user_id) do nothing;
  if not found then
    return;
  end if;
  update private.registration_counter
  set flutter_verified = flutter_verified + 1
  where id;
end
$$;

create function private.signup_channel_from_app_metadata(p_meta jsonb)
returns text
language sql
immutable
set search_path = ''
as $$
  select case
    when coalesce(p_meta ->> 'signup_channel', '') in ('flutter', 'website')
      then p_meta ->> 'signup_channel'
    else 'unknown'
  end
$$;

revoke all on function private.signup_channel_from_app_metadata(jsonb)
  from public, anon, authenticated;

create function private.capture_signup_origin()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_channel text := private.signup_channel_from_app_metadata(new.raw_app_meta_data);
begin
  insert into private.signup_origins (user_id, channel)
  values (new.id, v_channel)
  on conflict (user_id) do nothing;
  if new.email_confirmed_at is not null then
    perform private.count_flutter_verification(new.id);
  end if;
  return new;
end
$$;

create function private.freeze_signup_origin()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_next text := private.signup_channel_from_app_metadata(new.raw_app_meta_data);
  v_current text;
begin
  select origin.channel into v_current
  from private.signup_origins origin
  where origin.user_id = new.id;
  if v_current is null then
    insert into private.signup_origins (user_id, channel)
    values (new.id, v_next);
  elsif v_current = 'unknown' and v_next in ('flutter', 'website') then
    update private.signup_origins
    set channel = v_next
    where user_id = new.id;
    if v_next = 'flutter' and new.email_confirmed_at is not null then
      perform private.count_flutter_verification(new.id);
    end if;
  end if;
  return new;
end
$$;

create function private.count_confirmed_flutter_signup()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if old.email_confirmed_at is null and new.email_confirmed_at is not null then
    perform private.count_flutter_verification(new.id);
  end if;
  return new;
end
$$;

drop trigger if exists signup_origin_insert on auth.users;
create trigger signup_origin_insert
  after insert on auth.users
  for each row execute function private.capture_signup_origin();

drop trigger if exists signup_origin_confirm on auth.users;
create trigger signup_origin_confirm
  after update of email_confirmed_at on auth.users
  for each row execute function private.count_confirmed_flutter_signup();

drop trigger if exists signup_origin_stamp on auth.users;
create trigger signup_origin_stamp
  after update of raw_app_meta_data on auth.users
  for each row execute function private.freeze_signup_origin();

revoke all on function private.count_flutter_verification(uuid),
  private.capture_signup_origin(), private.count_confirmed_flutter_signup(),
  private.freeze_signup_origin()
  from public, anon, authenticated;

create function public.stamp_signup_origin(p_user uuid, p_channel text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_channel not in ('flutter', 'website') then
    raise exception 'invalid_signup_channel' using errcode = '23514';
  end if;
  update auth.users
  set raw_app_meta_data =
    coalesce(raw_app_meta_data, '{}'::jsonb)
    || jsonb_build_object('signup_channel', p_channel)
  where id = p_user;
  if not found then
    raise exception 'user_missing' using errcode = 'P0002';
  end if;
end
$$;

revoke all on function public.stamp_signup_origin(uuid, text)
  from public, anon, authenticated;
grant execute on function public.stamp_signup_origin(uuid, text) to service_role;

create function public.admin_registration_counter()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_row private.registration_counter;
begin
  perform private.assert_admin();
  select * into v_row from private.registration_counter where id;
  return jsonb_build_object(
    'baseline', v_row.baseline,
    'flutter_verified', v_row.flutter_verified,
    'displayed', v_row.baseline + v_row.flutter_verified,
    'baseline_kind', 'administrative_baseline'
  );
end
$$;

revoke all on function public.admin_registration_counter() from public, anon, authenticated;
grant execute on function public.admin_registration_counter() to authenticated;

create function public.admin_authorize_own_contact()
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_phone text;
  v_pattern text := '^\+(965[0-9]{8}|966[0-9]{9}|971[0-9]{9}|974[0-9]{8}|973[0-9]{8}|968[0-9]{8})$';
begin
  perform private.assert_admin();
  select settings.phone into v_phone
  from public.user_contact_settings settings
  where settings.user_id = v_uid
    and settings.phone ~ v_pattern;
  if v_phone is null then
    select settings.whatsapp_number into v_phone
    from public.user_contact_settings settings
    where settings.user_id = v_uid
      and settings.whatsapp_number ~ v_pattern;
  end if;
  if v_phone is null then
    raise exception 'contact_pool_empty' using errcode = '23514';
  end if;
  insert into private.authorized_contact_numbers (phone, owner_user_id)
  values (v_phone, v_uid)
  on conflict (phone) do nothing;
  if not exists (
    select 1 from private.authorized_contact_numbers pool
    where pool.phone = v_phone and pool.owner_user_id = v_uid
  ) then
    raise exception 'contact_not_owned' using errcode = '42501';
  end if;
  perform private.log_admin_action(
    'contact_pool.authorize', 'contact_number', null,
    jsonb_build_object('owner_user_id', v_uid));
  return v_phone;
end
$$;

revoke all on function public.admin_authorize_own_contact() from public, anon, authenticated;
grant execute on function public.admin_authorize_own_contact() to authenticated;

alter table public.listings
  add column listing_origin text not null default 'member'
    check (listing_origin in ('member', 'simulated')),
  add column in_app_chat boolean not null default true,
  add column sample_category text,
  add column sample_index integer;

alter table public.listings
  add constraint listings_sample_shape check (
    (
      listing_origin = 'member'
      and sample_category is null
      and sample_index is null
    )
    or (
      listing_origin = 'simulated'
      and in_app_chat = false
      and sample_category is not null
      and sample_index between 1 and 600
    )
  );

create unique index listings_simulated_slot
  on public.listings (sample_category, sample_index)
  where listing_origin = 'simulated';

create index listings_simulated_category_idx
  on public.listings (sample_category)
  where listing_origin = 'simulated';

create function private.protect_listing_origin()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user in ('anon', 'authenticated') then
    if tg_op = 'INSERT' then
      new.listing_origin := 'member';
      new.in_app_chat := true;
      new.sample_category := null;
      new.sample_index := null;
    else
      new.listing_origin := old.listing_origin;
      new.in_app_chat := old.in_app_chat;
      new.sample_category := old.sample_category;
      new.sample_index := old.sample_index;
    end if;
  end if;
  if new.listing_origin = 'simulated' then
    new.in_app_chat := false;
  end if;
  return new;
end
$$;

drop trigger if exists listings_16_origin on public.listings;
create trigger listings_16_origin
  before insert or update on public.listings
  for each row execute function private.protect_listing_origin();

revoke all on function private.protect_listing_origin() from public, anon, authenticated;

create or replace function private.enforce_rate_limit(p_action text, p_max integer, p_window interval)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_seconds double precision := extract(epoch from p_window);
  v_window timestamptz;
  v_hits integer;
begin
  if v_uid is null or private.is_service_role() then
    return;
  end if;
  if current_setting('alsoor.skip_listing_rate_limit', true) = 'on'
     and private.is_admin() then
    return;
  end if;
  v_window := to_timestamp(floor(extract(epoch from now()) / v_seconds) * v_seconds);
  insert into private.rate_limit_counters as c (key, window_start, hits)
  values (p_action || ':' || v_uid::text, v_window, 1)
  on conflict (key, window_start) do update set hits = c.hits + 1
  returning c.hits into v_hits;
  if v_hits > p_max then
    raise exception 'rate_limit_exceeded'
      using errcode = 'PT429',
            detail = format('Action %s is limited to %s per %s.', p_action, p_max, p_window);
  end if;
end
$$;

create function private.sample_listing_text(p_category text, p_index integer)
returns table (title text, description text, price_kwd numeric)
language plpgsql
immutable
set search_path = ''
as $$
declare
  v_ar text[];
  v_en text[];
  v_base numeric;
  v_step numeric;
  v_slot integer;
  v_variant integer;
  v_name_ar text;
  v_name_en text;
  v_disclaimer_ar text := 'هذا السجل نموذج توضيحي. ليس إعلانًا عن سلعة متوفرة للبيع، ولا يمثل تاجرًا، ولا يؤكد أن المنتج موجود.';
  v_disclaimer_en text := 'This record is a sample listing. It is not an advertisement for an item that is available for sale, it does not represent a merchant, and it does not confirm that a product is available.';
begin
  if p_index < 1 or p_index > 600 then
    raise exception 'invalid_sample_index' using errcode = '22023';
  end if;
  case p_category
    when 'vehicles' then
      v_ar := array['سيارة سيدان','سيارة دفع رباعي','شاحنة خفيفة','دراجة نارية','حافلة صغيرة','سيارة عائلية','سيارة اقتصادية','سيارة رياضية','فان','مركبة عمل','سيارة كلاسيكية','دراجة هوائية'];
      v_en := array['Sedan','SUV','Light truck','Motorcycle','Minibus','Family car','Economy car','Sports car','Van','Work vehicle','Classic car','Bicycle'];
      v_base := 900; v_step := 35;
    when 'real-estate' then
      v_ar := array['شقة','بيت','أرض','مكتب','محل','مستودع','استوديو','دور سكني','شاليه','مزرعة','غرفة','مجمع'];
      v_en := array['Apartment','House','Land plot','Office space','Shop space','Warehouse','Studio','Residential floor','Chalet','Farm','Room','Compound'];
      v_base := 18000; v_step := 250;
    when 'electronics' then
      v_ar := array['هاتف','حاسوب محمول','شاشة','جهاز لوحي','كاميرا','سماعة','طابعة','جهاز ألعاب','تلفاز','راوتر','ساعة ذكية','لوحة مفاتيح'];
      v_en := array['Phone','Laptop','Monitor','Tablet','Camera','Headphones','Printer','Game console','Television','Router','Smart watch','Keyboard'];
      v_base := 15; v_step := 2;
    when 'contracting' then
      v_ar := array['أعمال دهان','أعمال سباكة','أعمال كهرباء','أعمال جبس','أعمال بلاط','أعمال نجارة','أعمال تكييف','أعمال عزل','أعمال حدادة','أعمال ألمنيوم','أعمال ترميم','تنظيف موقع'];
      v_en := array['Paint work','Plumbing','Electrical work','Gypsum work','Tiling','Carpentry','Air-conditioning work','Insulation','Metalwork','Aluminum work','Restoration','Site cleaning'];
      v_base := 25; v_step := 4;
    when 'services' then
      v_ar := array['تنظيف','نقل عفش','صيانة عامة','توصيل','تصميم','تصوير','ترجمة','تدريب','استشارة','حراسة','تنسيق','إصلاح'];
      v_en := array['Cleaning','Moving','General maintenance','Delivery','Design','Photography','Translation','Training','Consultation','Security','Planning','Repair'];
      v_base := 8; v_step := 1.5;
    when 'camping' then
      v_ar := array['خيمة','كرسي تخييم','طاولة تخييم','فانوس','حقيبة نوم','موقد تخييم','مظلة','صندوق تبريد','فرش أرض','حبل','حقيبة إسعاف','حقيبة رحلات'];
      v_en := array['Tent','Camp chair','Camp table','Lantern','Sleeping bag','Camp stove','Canopy','Cooler box','Ground mat','Rope','First-aid kit','Travel bag'];
      v_base := 4; v_step := 0.75;
    when 'sports' then
      v_ar := array['كرة قدم','دراجة رياضية','أثقال','مضرب','كرة سلة','حذاء رياضي','حصيرة رياضية','قفاز رياضي','مرمى صغير','لوح تزلج','حبل قفز','ساعة رياضية'];
      v_en := array['Football','Exercise bike','Weights','Racket','Basketball','Sports shoes','Exercise mat','Sports gloves','Small goal','Skateboard','Jump rope','Sports watch'];
      v_base := 3; v_step := 0.5;
    when 'animals' then
      v_ar := array['طعام حيوانات','قفص','حوض','مقود','سرير حيوان','لعبة حيوان','وعاء طعام','صندوق نقل','فرشاة عناية','رمل عناية','حظيرة صغيرة','بيت طيور'];
      v_en := array['Pet food','Cage','Tank','Leash','Pet bed','Pet toy','Food bowl','Pet carrier','Grooming brush','Litter','Small pen','Bird house'];
      v_base := 1.5; v_step := 0.25;
    when 'fashion-family' then
      v_ar := array['قميص','فستان','حذاء','حقيبة','معطف','بنطال','عباية','غترة','ملابس أطفال','وشاح','حزام','قبعة'];
      v_en := array['Shirt','Dress','Shoes','Bag','Coat','Trousers','Abaya','Ghutra','Children''s clothes','Scarf','Belt','Cap'];
      v_base := 2; v_step := 0.5;
    when 'gifts' then
      v_ar := array['صندوق هدية','بطاقة معايدة','ورد صناعي','شمعة','إطار صورة','دمية','لعبة','طقم قرطاسية','كوب','وسادة صغيرة','تقويم','علبة تذكارية'];
      v_en := array['Gift box','Greeting card','Artificial flowers','Candle','Picture frame','Doll','Toy','Stationery set','Mug','Small cushion','Calendar','Keepsake box'];
      v_base := 1; v_step := 0.25;
    when 'furniture' then
      v_ar := array['كنبة','طاولة','كرسي','سرير','خزانة','مكتب','رف','سجادة','مرآة','أدراج','مكتبة','طاولة جانبية'];
      v_en := array['Sofa','Table','Chair','Bed','Wardrobe','Desk','Shelf','Rug','Mirror','Dresser','Bookcase','Side table'];
      v_base := 18; v_step := 3;
    when 'jobs' then
      v_ar := array['دور مكتبي','دور مبيعات','دور خدمة','دور تقني','دور تعليمي','دور قيادة','دور محاسبة','دور تصميم','دور حراسة','دور مطبخ','دور مستودع','دور استقبال'];
      v_en := array['Office role','Sales role','Service role','Technical role','Teaching role','Driving role','Accounting role','Design role','Security role','Kitchen role','Warehouse role','Reception role'];
      v_base := 150; v_step := 4;
    when 'education' then
      v_ar := array['كتاب','دورة تعليمية','دفتر','آلة حاسبة','حقيبة مدرسية','سبورة','طقم أقلام','قاموس','مجسم تعليمي','آلة تدريب','مقعد دراسة','حاسوب تعليمي'];
      v_en := array['Book','Course','Notebook','Calculator','School bag','Board','Pen set','Dictionary','Teaching model','Practice instrument','Study seat','Learning computer'];
      v_base := 2; v_step := 0.5;
    when 'miscellaneous' then
      v_ar := array['صندوق','أداة','جهاز صغير','قطعة','طقم','حقيبة أدوات','حاوية','لوحة','سلك','مصباح','منظم','ملحق'];
      v_en := array['Box','Tool','Small device','Part','Set','Tool bag','Container','Panel','Cable','Lamp','Organizer','Accessory'];
      v_base := 1; v_step := 0.25;
    else
      raise exception 'invalid_category' using errcode = '22023';
  end case;
  v_slot := ((p_index - 1) % 12) + 1;
  v_variant := ((p_index - 1) / 12) + 1;
  v_name_ar := v_ar[v_slot];
  v_name_en := v_en[v_slot];
  title := 'نموذج توضيحي — ' || v_name_ar || ' ' || v_variant::text;
  description := v_disclaimer_ar || ' ' || v_name_ar || '.' || E'\n\n' || v_disclaimer_en || ' ' || v_name_en || '.';
  price_kwd := round(v_base + (v_variant - 1) * v_step, 3);
  return next;
end
$$;

revoke all on function private.sample_listing_text(text, integer)
  from public, anon, authenticated;

create function private.sample_listing_attributes(p_category_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_attributes jsonb := '{}'::jsonb;
  v_def public.category_attributes;
  v_option text;
begin
  for v_def in
    select attribute.*
    from public.category_attributes attribute
    where attribute.category_id = p_category_id
      and attribute.is_active
      and attribute.is_required
  loop
    if v_def.data_type = 'boolean' then
      v_attributes := v_attributes || jsonb_build_object(v_def.key, false);
    elsif v_def.data_type in ('integer', 'number') then
      v_attributes := v_attributes || jsonb_build_object(v_def.key, coalesce(v_def.min_value, 0));
    elsif v_def.data_type = 'date' then
      v_attributes := v_attributes || jsonb_build_object(v_def.key, '2026-01-01');
    elsif v_def.data_type in ('select', 'multi_select') then
      select option.value ->> 'value' into v_option
      from jsonb_array_elements(coalesce(v_def.options, '[]'::jsonb)) option(value)
      where jsonb_typeof(option.value -> 'value') = 'string'
      limit 1;
      if v_option is null then
        raise exception 'invalid_attributes' using errcode = '23514';
      end if;
      if v_def.data_type = 'select' then
        v_attributes := v_attributes || jsonb_build_object(v_def.key, v_option);
      else
        v_attributes := v_attributes || jsonb_build_object(v_def.key, jsonb_build_array(v_option));
      end if;
    else
      v_attributes := v_attributes || jsonb_build_object(v_def.key, 'نموذج');
    end if;
  end loop;
  return v_attributes;
end
$$;

revoke all on function private.sample_listing_attributes(uuid)
  from public, anon, authenticated;

create function public.admin_generate_simulated_listings(p_category text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_category uuid;
  v_country uuid;
  v_phone text;
  v_index integer;
  v_created integer := 0;
  v_total integer;
  v_copy record;
  v_batch integer := 100;
begin
  perform private.assert_admin();
  if p_category not in (
    'vehicles', 'real-estate', 'electronics', 'contracting', 'services',
    'camping', 'sports', 'animals', 'fashion-family', 'gifts', 'furniture',
    'jobs', 'education', 'miscellaneous'
  ) then
    raise exception 'invalid_category' using errcode = '22023';
  end if;
  select pool.phone into v_phone
  from private.authorized_contact_numbers pool
  where pool.owner_user_id = v_uid
  order by pool.created_at
  limit 1;
  if v_phone is null then
    raise exception 'contact_pool_empty' using errcode = '23514';
  end if;
  select category.id into v_category
  from public.categories category
  where category.slug = p_category
    and category.parent_id is null
    and category.is_active;
  if v_category is null then
    raise exception 'invalid_category' using errcode = '22023';
  end if;
  select country.id into v_country
  from public.countries country
  where country.code = 'KW'
  limit 1;
  if v_country is null then
    raise exception 'country_required' using errcode = '23514';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('simulated-listing:' || p_category, 0));
  perform set_config('alsoor.skip_listing_rate_limit', 'on', true);
  perform set_config('statement_timeout', '55000', true);
  for v_index in
    select sample.index
    from generate_series(1, 600) sample(index)
    where not exists (
      select 1 from public.listings existing
      where existing.listing_origin = 'simulated'
        and existing.sample_category = p_category
        and existing.sample_index = sample.index
    )
    order by sample.index
    limit v_batch
  loop
    select * into v_copy from private.sample_listing_text(p_category, v_index);
    insert into public.listings (
      owner_id, category_id, country_id, title, description, price_kwd,
      condition, attributes, status, published_at, ranked_at, expires_at,
      contact_phone, contact_phone_published, listing_origin, in_app_chat,
      sample_category, sample_index
    ) values (
      v_uid, v_category, v_country, v_copy.title, v_copy.description, v_copy.price_kwd,
      'not_applicable', private.sample_listing_attributes(v_category), 'active',
      now(), now(), now() + private.listing_duration(),
      v_phone, true, 'simulated', false, p_category, v_index
    );
    v_created := v_created + 1;
  end loop;
  select count(*) into v_total
  from public.listings listing
  where listing.listing_origin = 'simulated'
    and listing.sample_category = p_category;
  perform private.log_admin_action(
    'simulated_listings.generate', 'listing', null,
    jsonb_build_object('category', p_category, 'created', v_created, 'total', v_total));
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

create function public.admin_simulated_listing_counts()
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
    'total', (
      select count(*) from public.listings listing
      where listing.listing_origin = 'simulated'
    ),
    'categories', (
      select coalesce(jsonb_agg(jsonb_build_object(
        'slug', category.slug,
        'count', coalesce(sample.n, 0)
      ) order by category.sort_order, category.slug), '[]'::jsonb)
      from public.categories category
      left join (
        select sample_category, count(*) as n
        from public.listings
        where listing_origin = 'simulated'
        group by sample_category
      ) sample on sample.sample_category = category.slug
      where category.parent_id is null
        and category.slug in (
          'vehicles', 'real-estate', 'electronics', 'contracting', 'services',
          'camping', 'sports', 'animals', 'fashion-family', 'gifts', 'furniture',
          'jobs', 'education', 'miscellaneous'
        )
    )
  );
end
$$;

revoke all on function public.admin_simulated_listing_counts() from public, anon, authenticated;
grant execute on function public.admin_simulated_listing_counts() to authenticated;

create function public.admin_simulated_listings(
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
  v_limit integer := least(greatest(coalesce(p_limit, 50), 1), 600);
  v_offset integer := greatest(coalesce(p_offset, 0), 0);
  v_query text := btrim(coalesce(p_query, ''));
  v_like text;
  v_total integer;
  v_rows jsonb;
begin
  perform private.assert_admin();
  if p_category is not null and p_category <> '' and p_category not in (
    'vehicles', 'real-estate', 'electronics', 'contracting', 'services',
    'camping', 'sports', 'animals', 'fashion-family', 'gifts', 'furniture',
    'jobs', 'education', 'miscellaneous'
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

create function public.admin_delete_simulated_listings(p_ids uuid[])
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
  v_deleted integer := 0;
begin
  perform private.assert_admin();
  if p_ids is null or cardinality(p_ids) = 0 or cardinality(p_ids) > 100 then
    raise exception 'invalid_selection' using errcode = '22023';
  end if;
  if exists (
    select 1
    from unnest(p_ids) requested(id)
    where not exists (
      select 1 from public.listings listing
      where listing.id = requested.id
        and listing.listing_origin = 'simulated'
    )
  ) then
    raise exception 'not_simulated_listing' using errcode = '42501';
  end if;
  for v_id in select distinct requested.id from unnest(p_ids) requested(id) loop
    perform private.purge_listing(v_id);
    v_deleted := v_deleted + 1;
  end loop;
  perform private.log_admin_action(
    'simulated_listings.delete', 'listing', null,
    jsonb_build_object('deleted', v_deleted));
  return jsonb_build_object('deleted', v_deleted);
end
$$;

revoke all on function public.admin_delete_simulated_listings(uuid[])
  from public, anon, authenticated;
grant execute on function public.admin_delete_simulated_listings(uuid[]) to authenticated;

create function public.admin_delete_all_simulated_listings(p_category text)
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
  if p_category is not null and p_category <> '' and p_category not in (
    'vehicles', 'real-estate', 'electronics', 'contracting', 'services',
    'camping', 'sports', 'animals', 'fashion-family', 'gifts', 'furniture',
    'jobs', 'education', 'miscellaneous'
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

create or replace function public.start_conversation(p_listing_id uuid)
returns public.conversations
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_listing public.listings;
begin
  perform private.assert_active_user(v_uid);
  select * into v_listing from public.listings l
  where l.id = p_listing_id
    and l.status in ('active', 'reserved')
    and l.expires_at > now();
  if not found then
    raise exception 'listing_not_found' using errcode = 'PT404';
  end if;
  if v_listing.listing_origin = 'simulated' or v_listing.in_app_chat = false then
    raise exception 'listing_chat_disabled' using errcode = '23514';
  end if;
  if v_listing.owner_id = v_uid
     or (v_listing.company_id is not null and private.is_company_member(v_listing.company_id)) then
    raise exception 'cannot_message_own_listing' using errcode = '23514';
  end if;

  if v_listing.company_id is null then
    return public.start_direct_conversation(v_listing.owner_id, null);
  end if;
  return public.start_direct_conversation(null, v_listing.company_id);
end
$$;

create or replace function public.get_listing_contact(p_listing_id uuid)
returns table (
  seller_name text,
  phone text,
  whatsapp_number text,
  allow_chat boolean,
  allow_calls boolean,
  allow_whatsapp boolean
)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_listing public.listings;
begin
  perform private.assert_active_user(v_uid);
  perform private.enforce_rate_limit('listing_contact', 100, interval '1 hour');
  select * into v_listing from public.listings l
  where l.id = p_listing_id and l.status in ('active', 'reserved') and l.expires_at > now();
  if not found then
    raise exception 'listing_not_found' using errcode = 'PT404';
  end if;
  if private.is_blocked_between(v_uid, v_listing.owner_id) then
    raise exception 'user_blocked' using errcode = '42501';
  end if;
  if v_listing.listing_origin = 'simulated' or v_listing.in_app_chat = false then
    return query
      select p.display_name,
             v_listing.contact_phone,
             v_listing.contact_phone,
             false,
             v_listing.contact_phone is not null,
             v_listing.contact_phone is not null
      from public.profiles p
      where p.id = v_listing.owner_id;
    return;
  end if;

  if v_listing.owner_id <> v_uid then
    insert into private.listing_view_dedupe (listing_id, viewer_key, day)
    values (p_listing_id, 'contact:u:' || v_uid::text, current_date)
    on conflict do nothing;
    if found then
      perform private.bump_listing_stat(p_listing_id, 'contacts', 1);
    end if;
  end if;

  if v_listing.company_id is not null then
    return query
      select coalesce(c.name_en, c.name_ar), c.phone, null::text, true, c.phone is not null, false
      from public.companies c where c.id = v_listing.company_id;
  else
    return query
      select p.display_name,
             case when s.show_phone and s.allow_calls then s.phone end,
             case when s.allow_whatsapp then s.whatsapp_number end,
             s.allow_chat, s.allow_calls and s.show_phone and s.phone is not null,
             s.allow_whatsapp and s.whatsapp_number is not null
      from public.profiles p
      join public.user_contact_settings s on s.user_id = p.id
      where p.id = v_listing.owner_id;
  end if;
end
$$;

create or replace function public.admin_statistics(p_from timestamptz, p_to timestamptz)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_now timestamptz := now();
  v_today timestamptz := date_trunc('day', timezone('Asia/Kuwait', v_now)) at time zone 'Asia/Kuwait';
  v_week timestamptz := date_trunc('week', timezone('Asia/Kuwait', v_now)) at time zone 'Asia/Kuwait';
  v_month timestamptz := date_trunc('month', timezone('Asia/Kuwait', v_now)) at time zone 'Asia/Kuwait';
  v_stories jsonb;
begin
  perform private.assert_admin();
  if p_from is null or p_to is null or p_to <= p_from or p_to - p_from > interval '366 days' then
    raise exception 'invalid_statistics_range' using errcode = '22023';
  end if;
  if to_regclass('public.official_stories') is null then
    v_stories := null;
  else
    execute $stories$
      select jsonb_build_object(
        'total', count(*) filter (where deleted_at is null),
        'active', count(*) filter (where deleted_at is null and expires_at > now()),
        'expired', count(*) filter (where deleted_at is null and expires_at <= now())
      )
      from public.official_stories
    $stories$ into v_stories;
  end if;
  return jsonb_build_object(
    'users', jsonb_build_object(
      'total', (select count(*) from public.profiles),
      'today', (select count(*) from public.profiles where created_at >= v_today and created_at < v_today + interval '1 day'),
      'week', (select count(*) from public.profiles where created_at >= v_week and created_at < v_now),
      'month', (select count(*) from public.profiles where created_at >= v_month and created_at < v_now),
      'period', (select count(*) from public.profiles where created_at >= p_from and created_at < p_to),
      'personal', (select count(*) from public.profiles where account_type = 'personal'),
      'company', (select count(*) from public.profiles where account_type = 'company'),
      'verified', (select count(*) from public.profiles where is_verified),
      'unverified', (select count(*) from public.profiles where not is_verified),
      'suspended', (select count(*) from public.profiles where status = 'suspended')
    ),
    'verification', jsonb_build_object(
      'total', (select count(*) from public.verification_requests),
      'pending', (select count(*) from public.verification_requests where status = 'pending'),
      'approved', (select count(*) from public.verification_requests where status = 'approved'),
      'rejected', (select count(*) from public.verification_requests where status = 'rejected'),
      'expired', null,
      'verified_individuals', (select count(*) from public.profiles where is_verified and account_type = 'personal'),
      'verified_companies', (select count(*) from public.companies where is_verified and status = 'approved')
    ),
    'listings', jsonb_build_object(
      'total', (select count(*) from public.listings where listing_origin = 'member'),
      'active', (select count(*) from public.listings where listing_origin = 'member' and status = 'active' and expires_at > v_now),
      'sold', (select count(*) from public.listings where listing_origin = 'member' and status = 'sold'),
      'expired', (select count(*) from public.listings where listing_origin = 'member' and status = 'expired'),
      'removed', (select count(*) from public.listings where listing_origin = 'member' and status = 'removed'),
      'period', (select count(*) from public.listings where listing_origin = 'member' and created_at >= p_from and created_at < p_to),
      'pinned', (select count(*) from public.listings where listing_origin = 'member' and pinned_at is not null),
      'by_country', (
        select coalesce(jsonb_agg(jsonb_build_object(
          'label_en', c.name_en, 'label_ar', c.name_ar, 'count', s.n
        ) order by s.n desc), '[]'::jsonb)
        from (
          select country_id, count(*) as n
          from public.listings
          where country_id is not null and listing_origin = 'member'
          group by country_id
        ) s
        join public.countries c on c.id = s.country_id
      ),
      'by_category', (
        select coalesce(jsonb_agg(jsonb_build_object(
          'label_en', c.name_en, 'label_ar', c.name_ar, 'count', s.n
        ) order by s.n desc), '[]'::jsonb)
        from (
          select coalesce(parent.id, child.id) as category_id, count(*) as n
          from public.listings listing
          join public.categories child on child.id = listing.category_id
          left join public.categories parent on parent.id = child.parent_id
          where listing.listing_origin = 'member'
          group by 1
        ) s
        join public.categories c on c.id = s.category_id
      )
    ),
    'moderation', jsonb_build_object(
      'reports_open', (select count(*) from public.reports where status = 'open'),
      'reports_in_review', (select count(*) from public.reports where status = 'in_review'),
      'reports_resolved', (select count(*) from public.reports where status = 'resolved'),
      'reports_dismissed', (select count(*) from public.reports where status = 'dismissed'),
      'pending_appeals', (select count(*) from public.appeals where status = 'pending'),
      'conversations', (select count(*) from public.conversations),
      'support_inquiries', (
        select count(*) from public.support_tickets where category <> 'advertising'
      )
    ),
    'advertising', jsonb_build_object(
      'total', (select count(*) from public.banners),
      'active', (
        select count(*) from public.banners
        where is_active and starts_at <= v_now and ends_at > v_now
      ),
      'expired', (select count(*) from public.banners where ends_at <= v_now),
      'scheduled', (select count(*) from public.banners where starts_at > v_now)
    ),
    'stories', v_stories
  );
end
$$;
