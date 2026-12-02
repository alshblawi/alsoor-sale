-- ALSOOR demo listings.
-- Sample data only. Run by hand in the Supabase SQL editor as the database
-- owner (postgres). Do not run as anon or authenticated.
--
-- The hosted database read on 4 Nov 2026 had 14 main categories and 64 leaf
-- subcategories, so this file expects 640 listings. When you run it, it
-- counts the active leaves again and fills any new leaf with clearly marked
-- sample copy.
--
-- It inserts only for the ALSOOR Demo account. It does not update or delete
-- customer listings. Running it again skips slots that already exist.
-- Listings are inserted already active, so the draft-to-active notification
-- is not queued. The demo account has every notification channel off, and
-- any notice or outbox row created during this transaction is removed
-- before commit.
-- No photos are attached, because a wrong picture would be misleading.
-- No reviews, ratings, messages, or payments are created.

begin;

do $seed$
declare
  v_owner uuid;
  v_created boolean := false;
  v_country uuid;
  v_limit integer;
  v_live integer;
  v_leaves integer;
  v_company uuid;
  v_existing_company uuid;
  v_duration integer;
  v_expected integer;
  v_ready integer;
  v_bad integer;
begin
  if current_user in ('anon', 'authenticated', 'authenticator') then
    raise exception 'demo_seed_requires_database_owner'
      using errcode = '42501',
            detail = 'Run this script in the SQL editor as the database owner.';
  end if;

  select id into v_country from public.countries where code = 'KW';
  if v_country is null then
    raise exception 'kuwait_missing' using errcode = 'P0002';
  end if;

  select id into v_owner from auth.users where lower(email) = 'alsoor.demo@example.com';
  if v_owner is null then
    insert into auth.users (
      id, email, email_confirmed_at, aud, role, raw_user_meta_data, raw_app_meta_data
    ) values (
      gen_random_uuid(),
      'alsoor.demo@example.com',
      now(),
      'authenticated',
      'authenticated',
      '{"display_name":"ALSOOR Demo","preferred_language":"en"}'::jsonb,
      '{"provider":"email","providers":["email"]}'::jsonb
    )
    returning id into v_owner;
    v_created := true;
  end if;

  if not exists (select 1 from public.profiles where id = v_owner) then
    raise exception 'demo_profile_missing' using errcode = 'P0002',
      detail = 'The auth user exists but no profile was created.';
  end if;

  -- An existing login with this email is reused only when it is already the
  -- demo profile. A different name, or a chosen username, stops the script
  -- before any profile or listing row is changed.
  if not v_created
     and (
       (select display_name from public.profiles where id = v_owner) is distinct from 'ALSOOR Demo'
       or (
         (select username from public.profiles where id = v_owner) is not null
         and lower((select username from public.profiles where id = v_owner)) is distinct from 'alsoor_demo'
       )
     ) then
    raise exception 'demo_email_belongs_to_another_account' using errcode = '23505',
      detail = 'alsoor.demo@example.com is already used by another account.';
  end if;

  if exists (
    select 1 from public.profiles
    where lower(username) = 'alsoor_demo' and id <> v_owner
  ) then
    raise exception 'demo_username_taken' using errcode = '23505';
  end if;

  update public.profiles
  set display_name = 'ALSOOR Demo',
      username = 'alsoor_demo',
      bio = 'Demo account for ALSOOR sample listings. Not a seller.',
      account_type = 'personal',
      country_id = v_country,
      city_id = (select id from public.cities where country_id = v_country and slug = 'capital'),
      preferred_language = 'en'
  where id = v_owner;

  insert into public.notification_preferences (
    user_id, notification_type, in_app_enabled, push_enabled, email_enabled
  )
  select v_owner, kind, false, false, false
  from unnest(enum_range(null::public.notification_type)) as kind
  on conflict (user_id, notification_type) do update
  set in_app_enabled = false, push_enabled = false, email_enabled = false;

  select count(*) into v_leaves
  from public.categories c
  where c.is_active
    and not exists (select 1 from public.categories child where child.parent_id = c.id);

  select count(*) into v_live
  from public.listings l
  where l.owner_id = v_owner
    and l.company_id is null
    and l.status in ('active', 'reserved')
    and l.expires_at > now();

  v_limit := private.individual_active_listing_limit();
  v_company := null;
  if v_limit > 0 and v_live + (v_leaves * 10) > v_limit then
    select id into v_existing_company
    from public.companies
    where lower(slug) = 'alsoor-demo';
    if v_existing_company is not null
       and (select owner_id from public.companies where id = v_existing_company) <> v_owner then
      raise exception 'demo_company_slug_taken' using errcode = '23505';
    end if;
    if v_existing_company is null then
      insert into public.companies (
        slug, name_en, name_ar, description, country_id, city_id, phone, email,
        status, approved_at, license_expires_at, owner_id, created_by
      ) values (
        'alsoor-demo',
        'ALSOOR Demo',
        'السور تجريبي',
        'Demo company for sample listings. Not a real business.',
        v_country,
        (select id from public.cities where country_id = v_country and slug = 'capital'),
        '+96500000000',
        'alsoor.demo@example.com',
        'approved',
        now(),
        now() + interval '2 years',
        v_owner,
        v_owner
      )
      returning id into v_company;
    else
      v_company := v_existing_company;
    end if;
    if not private.company_can_publish(v_company) then
      raise exception 'demo_company_cannot_publish' using errcode = '23514',
        detail = 'The ALSOOR Demo company must stay approved with a future licence date.';
    end if;
  end if;

  select coalesce((select value from public.app_settings where key = 'listing_duration_days'), 30)
  into v_duration;

  create temp table demo_ctx on commit drop as
  select v_owner as owner_id, v_company as company_id, v_country as country_id, v_duration as duration_days;

  create temp table demo_catalog (
    slug text not null,
    n integer not null,
    title_en text not null,
    title_ar text not null,
    spec_en text not null,
    spec_ar text not null,
    price numeric(12, 3) not null,
    condition text not null,
    city_slug text not null,
    area_en text not null,
    area_ar text not null,
    gov_en text not null,
    gov_ar text not null,
    attributes jsonb not null,
    negotiable boolean not null,
    primary key (slug, n)
  ) on commit drop;
end
$seed$;

insert into demo_catalog (
  slug, n, title_en, title_ar, spec_en, spec_ar, price, condition,
  city_slug, area_en, area_ar, gov_en, gov_ar, attributes, negotiable
) values
('vehicles-cars', 1, '2019 Toyota Camry', 'تويوتا كامري 2019', 'Automatic petrol sedan, 78,000 km, silver, Kuwait agency service.', 'سيدان بنزين أوتوماتيك، 78000 كم، فضي، صيانة الوكالة.', 4850.000, 'used', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{"make": "Toyota", "model": "Camry", "year": 2019, "mileage_km": 78000, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-cars', 2, '2016 Nissan Patrol', 'نيسان باترول 2016', 'Platinum V8, 142,000 km, beige interior, full option.', 'بلاتينوم 8 سلندر، 142000 كم، داخلي بيج، فل.', 8900.000, 'used', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{"make": "Nissan", "model": "Patrol", "year": 2016, "mileage_km": 142000, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-cars', 3, '2021 Hyundai Elantra', 'هيونداي إلنترا 2021', '1.6 petrol, 41,000 km, white, one owner.', '1.6 بنزين، 41000 كم، أبيض، مالك واحد.', 3650.000, 'used', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{"make": "Hyundai", "model": "Elantra", "year": 2021, "mileage_km": 41000, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-cars', 4, '2020 Kia Sportage', 'كيا سبورتاج 2020', '2.0 crossover, 63,000 km, grey, panoramic roof.', 'كروس 2.0، 63000 كم، رمادي، فتحة سقف.', 5200.000, 'used', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{"make": "Kia", "model": "Sportage", "year": 2020, "mileage_km": 63000, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-cars', 5, '2018 Honda Accord', 'هوندا أكورد 2018', 'Sport trim, 97,000 km, black, new tyres.', 'فئة سبورت، 97000 كم، أسود، إطارات جديدة.', 4100.000, 'used', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{"make": "Honda", "model": "Accord", "year": 2018, "mileage_km": 97000, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-cars', 6, '2017 Chevrolet Tahoe', 'شيفروليه تاهو 2017', 'LT V8, 128,000 km, white, seven seats.', 'فئة LT ثمانية سلندر، 128000 كم، أبيض، سبعة مقاعد.', 7400.000, 'used', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{"make": "Chevrolet", "model": "Tahoe", "year": 2017, "mileage_km": 128000, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-cars', 7, '2019 Lexus ES 350', 'لكزس ES 350 موديل 2019', 'Full option, 54,000 km, pearl white, agency maintained.', 'فل أوبشن، 54000 كم، أبيض لؤلؤي، صيانة الوكالة.', 9100.000, 'used', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{"make": "Lexus", "model": "ES 350", "year": 2019, "mileage_km": 54000, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-cars', 8, '2015 Mitsubishi Pajero', 'ميتسوبيشي باجيرو 2015', '3.8 petrol, 156,000 km, silver, clean interior.', '3.8 بنزين، 156000 كم، فضي، داخلية نظيفة.', 4300.000, 'used', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{"make": "Mitsubishi", "model": "Pajero", "year": 2015, "mileage_km": 156000, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-cars', 9, '2014 Toyota Land Cruiser', 'تويوتا لاند كروزر 2014', 'GXR V8, 188,000 km, white, recently serviced.', 'GXR ثمانية سلندر، 188000 كم، أبيض، صيانة حديثة.', 12500.000, 'used', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{"make": "Toyota", "model": "Land Cruiser", "year": 2014, "mileage_km": 188000, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-cars', 10, '2022 Mazda 6', 'مازدا 6 موديل 2022', '2.5 petrol, 29,000 km, red, still under dealer care.', '2.5 بنزين، 29000 كم، أحمر، متابعة الوكيل.', 5450.000, 'used', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{"make": "Mazda", "model": "6", "year": 2022, "mileage_km": 29000, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-motorcycles', 1, '2020 Honda CB500F', 'هوندا CB500F موديل 2020', 'Naked bike, 18,000 km, black, two keys.', 'دراجة نيكد، 18000 كم، سوداء، مفتاحان.', 1450.000, 'used', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{"make": "Honda", "model": "CB500F", "year": 2020, "mileage_km": 18000, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-motorcycles', 2, '2019 Yamaha MT-07', 'ياماها MT-07 موديل 2019', 'Parallel twin, 22,400 km, grey, slip-on exhaust.', 'محرك ثنائي، 22400 كم، رمادي، شكمان رياضي.', 1850.000, 'used', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{"make": "Yamaha", "model": "MT-07", "year": 2019, "mileage_km": 22400, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-motorcycles', 3, '2018 Kawasaki Ninja 400', 'كاواساكي نينجا 400 موديل 2018', 'Sport fairing, 15,200 km, green, fresh chain.', 'رياضية، 15200 كم، خضراء، جنزير جديد.', 1600.000, 'used', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{"make": "Kawasaki", "model": "Ninja 400", "year": 2018, "mileage_km": 15200, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-motorcycles', 4, '2021 Suzuki GSX-S750', 'سوزوكي GSX-S750 موديل 2021', 'Street bike, 9,800 km, blue, service book.', 'دراجة شارع، 9800 كم، زرقاء، دفتر صيانة.', 2400.000, 'used', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{"make": "Suzuki", "model": "GSX-S750", "year": 2021, "mileage_km": 9800, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-motorcycles', 5, '2017 Harley-Davidson Iron 883', 'هارلي ديفيدسون آيرون 883 موديل 2017', 'Cruiser, 28,000 km, black, stage 1 air filter.', 'كروزر، 28000 كم، سوداء، فلتر هواء.', 3200.000, 'used', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{"make": "Harley-Davidson", "model": "Iron 883", "year": 2017, "mileage_km": 28000, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-motorcycles', 6, '2022 Royal Enfield Classic 350', 'رويال إنفيلد كلاسيك 350 موديل 2022', 'Retro single, 6,400 km, maroon, weekend use.', 'كلاسيكية، 6400 كم، عنابي، استخدام خفيف.', 980.000, 'used', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{"make": "Royal Enfield", "model": "Classic 350", "year": 2022, "mileage_km": 6400, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-motorcycles', 7, '2016 BMW G310R', 'بي إم دبليو G310R موديل 2016', 'City bike, 31,000 km, white, new battery.', 'دراجة مدينة، 31000 كم، بيضاء، بطارية جديدة.', 1100.000, 'used', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{"make": "BMW", "model": "G310R", "year": 2016, "mileage_km": 31000, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-motorcycles', 8, '2019 KTM Duke 390', 'KTM ديوك 390 موديل 2019', 'Orange, 14,700 km, quickshifter, one owner.', 'برتقالي، 14700 كم، كويك شيفتر، مالك واحد.', 1550.000, 'used', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{"make": "KTM", "model": "Duke 390", "year": 2019, "mileage_km": 14700, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-motorcycles', 9, '2015 Honda CRF250L', 'هوندا CRF250L موديل 2015', 'Dual sport, 19,500 km, red, knobby tyres.', 'طرق ووعر، 19500 كم، حمراء، إطارات وعر.', 1350.000, 'used', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{"make": "Honda", "model": "CRF250L", "year": 2015, "mileage_km": 19500, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-motorcycles', 10, '2023 Yamaha R3', 'ياماها R3 موديل 2023', 'Supersport, 3,200 km, blue, still like new.', 'رياضية، 3200 كم، زرقاء، حالتها شبه جديدة.', 2100.000, 'like_new', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{"make": "Yamaha", "model": "R3", "year": 2023, "mileage_km": 3200, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-trucks', 1, '2018 Isuzu NPR box truck', 'إيسوزو NPR صندوق 2018', 'Diesel, 210,000 km, closed box, Kuwait plates.', 'ديزل، 210000 كم، صندوق مغلق، لوحات كويت.', 7200.000, 'used', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{"make": "Isuzu", "model": "NPR", "year": 2018, "mileage_km": 210000, "transmission": "manual", "fuel_type": "diesel"}'::jsonb, true),
('vehicles-trucks', 2, '2016 Mitsubishi Canter', 'ميتسوبيشي كانتر 2016', '3 ton diesel, 240,000 km, dropside, working fridge unit removed.', 'ديزل 3 طن، 240000 كم، جوانب، بدون ثلاجة.', 6500.000, 'used', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{"make": "Mitsubishi", "model": "Canter", "year": 2016, "mileage_km": 240000, "transmission": "manual", "fuel_type": "diesel"}'::jsonb, true),
('vehicles-trucks', 3, '2019 Hino 300', 'هينو 300 موديل 2019', 'Wide cab diesel, 160,000 km, curtain side.', 'كابينة عريضة ديزل، 160000 كم، ستارة جانبية.', 9800.000, 'used', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{"make": "Hino", "model": "300", "year": 2019, "mileage_km": 160000, "transmission": "manual", "fuel_type": "diesel"}'::jsonb, true),
('vehicles-trucks', 4, '2014 Toyota Dyna', 'تويوتا دينا 2014', 'Light truck, 190,000 km, white, double rear wheels.', 'نقل خفيف، 190000 كم، أبيض، دبل خلف.', 5400.000, 'used', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{"make": "Toyota", "model": "Dyna", "year": 2014, "mileage_km": 190000, "transmission": "manual", "fuel_type": "diesel"}'::jsonb, true),
('vehicles-trucks', 5, '2020 Isuzu FVR', 'إيسوزو FVR موديل 2020', '9 ton diesel, 120,000 km, steel flatbed.', '9 طن ديزل، 120000 كم، سطح حديد.', 14500.000, 'used', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{"make": "Isuzu", "model": "FVR", "year": 2020, "mileage_km": 120000, "transmission": "manual", "fuel_type": "diesel"}'::jsonb, true),
('vehicles-trucks', 6, '2017 Hyundai HD65', 'هيونداي HD65 موديل 2017', 'Diesel, 175,000 km, dry box, new clutch.', 'ديزل، 175000 كم، صندوق جاف، كلتش جديد.', 6100.000, 'used', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{"make": "Hyundai", "model": "HD65", "year": 2017, "mileage_km": 175000, "transmission": "manual", "fuel_type": "diesel"}'::jsonb, true),
('vehicles-trucks', 7, '2015 Fuso Canter', 'فوسو كانتر 2015', 'Diesel, 230,000 km, tipper bed for light loads.', 'ديزل، 230000 كم، قلاب للأحمال الخفيفة.', 5800.000, 'used', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{"make": "Fuso", "model": "Canter", "year": 2015, "mileage_km": 230000, "transmission": "manual", "fuel_type": "diesel"}'::jsonb, true),
('vehicles-trucks', 8, '2021 Isuzu NPR refrigerated', 'إيسوزو NPR مبرد 2021', 'Diesel, 88,000 km, Carrier unit, minus 18 capable.', 'ديزل، 88000 كم، وحدة كاريير، تبريد حتى 18 تحت.', 11800.000, 'used', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{"make": "Isuzu", "model": "NPR Refrigerator", "year": 2021, "mileage_km": 88000, "transmission": "manual", "fuel_type": "diesel"}'::jsonb, true),
('vehicles-trucks', 9, '2013 Nissan Civilian truck', 'نيسان مدني نقل 2013', 'Diesel goods truck, 260,000 km, high roof box.', 'نقل ديزل، 260000 كم، صندوق سقف عال.', 4900.000, 'used', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{"make": "Nissan", "model": "Civilian", "year": 2013, "mileage_km": 260000, "transmission": "manual", "fuel_type": "diesel"}'::jsonb, true),
('vehicles-trucks', 10, '2019 JAC N75', 'جاك N75 موديل 2019', 'Diesel, 140,000 km, 4 ton payload, white.', 'ديزل، 140000 كم، حمولة 4 طن، أبيض.', 6900.000, 'used', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{"make": "JAC", "model": "N75", "year": 2019, "mileage_km": 140000, "transmission": "manual", "fuel_type": "diesel"}'::jsonb, true),
('vehicles-boats', 1, '2018 Gulf craft 27 ft', 'قارب خليجي 27 قدم 2018', 'Fibreglass, Yamaha 200 outboard, 420 hours, trailer included.', 'فايبر، ياماها 200، 420 ساعة، مع مقطورة.', 14500.000, 'used', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{"make": "Gulf Craft", "model": "27 Open", "year": 2018, "mileage_km": 420, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-boats', 2, '2016 Boston Whaler 210', 'بوسطن ويلر 210 موديل 2016', 'Centre console, Mercury 150, 610 hours, bimini.', 'كونسول وسطي، ميركوري 150، 610 ساعات، مظلة.', 18500.000, 'used', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{"make": "Boston Whaler", "model": "210", "year": 2016, "mileage_km": 610, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-boats', 3, '2020 Quicksilver 555', 'كويك سيلفر 555 موديل 2020', 'Open boat, Mercury 115, 180 hours, fish finder.', 'قارب مفتوح، ميركوري 115، 180 ساعة، سونار.', 9800.000, 'used', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{"make": "Quicksilver", "model": "555", "year": 2020, "mileage_km": 180, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-boats', 4, '2014 traditional wooden dhow', 'سنبوك خشبي 2014', '12 metre wooden hull, Yanmar diesel, 900 hours, recently varnished.', 'هيكل خشب 12 متر، يانمار ديزل، 900 ساعة، دهن حديث.', 22000.000, 'used', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{"make": "Local yard", "model": "Dhow 12m", "year": 2014, "mileage_km": 900, "transmission": "automatic", "fuel_type": "diesel"}'::jsonb, true),
('vehicles-boats', 5, '2019 Bayliner Element E18', 'بايلنر إليمنت E18 موديل 2019', 'Bowrider, MerCruiser 4.5, 260 hours, swim ladder.', 'باور رايدر، ميركروزر 4.5، 260 ساعة، سلم سباحة.', 11200.000, 'used', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{"make": "Bayliner", "model": "Element E18", "year": 2019, "mileage_km": 260, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-boats', 6, '2017 Zodiac Cadet 360', 'زودياك كاديت 360 موديل 2017', 'Inflatable, Tohatsu 25, 140 hours, repair kit included.', 'مطاط، توهاتسو 25، 140 ساعة، مع عدة إصلاح.', 3500.000, 'used', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{"make": "Zodiac", "model": "Cadet 360", "year": 2017, "mileage_km": 140, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-boats', 7, '2021 Sea Ray SPX 190', 'سي راي SPX 190 موديل 2021', 'Sport boat, MerCruiser 200, 95 hours, cover included.', 'قارب رياضي، ميركروزر 200، 95 ساعة، مع الغطاء.', 19800.000, 'used', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{"make": "Sea Ray", "model": "SPX 190", "year": 2021, "mileage_km": 95, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-boats', 8, '2015 fishing skiff 21 ft', 'طراد صيد 21 قدم 2015', 'Local fibreglass, Yamaha 115, 700 hours, live well.', 'فايبر محلي، ياماها 115، 700 ساعة، حوض طعم.', 6200.000, 'used', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{"make": "Local yard", "model": "Skiff 21", "year": 2015, "mileage_km": 700, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-boats', 9, '2013 jet ski Sea-Doo GTI', 'جت سكي سي دو GTI 2013', '3 seats, 160 hours, trailer, recently winterised.', '3 مقاعد، 160 ساعة، مع مقطورة، صيانة موسم.', 2800.000, 'used', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{"make": "Sea-Doo", "model": "GTI", "year": 2013, "mileage_km": 160, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-boats', 10, '2022 Yamaha FX Cruiser', 'ياماها FX كروزر 2022', 'Jet ski, 40 hours, blue, cover and trailer.', 'جت سكي، 40 ساعة، أزرق، غطاء ومقطورة.', 8900.000, 'like_new', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{"make": "Yamaha", "model": "FX Cruiser", "year": 2022, "mileage_km": 40, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-parts', 1, 'Toyota Camry 2018 headlight pair', 'زوج شمعات كامري 2018', 'Left and right halogen lamps, clear lenses, no cracks.', 'شمال ويمين هالوجين، عدسات سليمة.', 45.000, 'used', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{"make": "Toyota", "model": "Camry", "year": 2018, "mileage_km": 0, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-parts', 2, 'Nissan Patrol front bumper', 'صدام أمامي باترول', '2016 body style, pearl white, brackets included.', 'شكل 2016، أبيض لؤلؤي، مع القواعد.', 85.000, 'used', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{"make": "Nissan", "model": "Patrol", "year": 2016, "mileage_km": 0, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-parts', 3, 'Honda Accord alternator', 'دينمو أكورد', 'Tested 2018 unit, 90 amp, warranty from the workshop.', 'قطعة 2018 مفحوصة، 90 أمبير، ضمان الورشة.', 25.000, 'refurbished', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{"make": "Honda", "model": "Accord", "year": 2018, "mileage_km": 0, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-parts', 4, 'Kia Sportage alloy wheels', 'جنوط سبورتاج', '18 inch set of four, 2020, tyres at 70 percent.', 'طقم 18 إنش، 2020، الإطارات 70 بالمئة.', 120.000, 'used', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{"make": "Kia", "model": "Sportage", "year": 2020, "mileage_km": 0, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-parts', 5, 'Hyundai Elantra radiator', 'رديتر إلنترا', 'New aftermarket radiator for 2021 petrol.', 'رديتر جديد تجاري لموديل 2021 بنزين.', 35.000, 'new', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{"make": "Hyundai", "model": "Elantra", "year": 2021, "mileage_km": 0, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-parts', 6, 'Chevrolet Tahoe brake pads', 'فحمات فرامل تاهو', 'Front ceramic set for 2017, unopened box.', 'طقم أمامي سيراميك 2017، العلبة مقفلة.', 18.000, 'new', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{"make": "Chevrolet", "model": "Tahoe", "year": 2017, "mileage_km": 0, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-parts', 7, 'Lexus ES 2019 side mirror', 'مرايا ES 2019', 'Right mirror with indicator, white, motor works.', 'مرايا يمين مع إشارة، أبيض، الموتور يعمل.', 55.000, 'used', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{"make": "Lexus", "model": "ES", "year": 2019, "mileage_km": 0, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-parts', 8, 'Pajero rear shock absorbers', 'مساعدات خلفية باجيرو', 'Pair for 2015, gas shocks, still boxed.', 'زوج لموديل 2015، غاز، في الكرتون.', 40.000, 'new', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{"make": "Mitsubishi", "model": "Pajero", "year": 2015, "mileage_km": 0, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-parts', 9, 'Land Cruiser 2014 starter', 'سلف لاند كروزر 2014', 'Rebuilt starter, bench tested, core not required.', 'سلف مجدد ومفحوص، بدون شرط إرجاع القديم.', 65.000, 'refurbished', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{"make": "Toyota", "model": "Land Cruiser", "year": 2014, "mileage_km": 0, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('vehicles-parts', 10, 'Mazda 6 2022 cabin filter', 'فلتر مكيف مازدا 6 2022', 'Genuine carbon cabin filter, sealed.', 'فلتر مكيف أصلي كربوني، مغلف.', 8.000, 'new', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{"make": "Mazda", "model": "6", "year": 2022, "mileage_km": 0, "transmission": "automatic", "fuel_type": "petrol"}'::jsonb, true),
('real-estate-apartments', 1, '2 bedroom apartment for rent', 'شقة غرفتين للإيجار', '110 sqm, first floor, balcony, one covered parking.', '110 متر، الدور الأول، بلكونة، موقف مظلل.', 280.000, 'not_applicable', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{"listing_purpose": "rent", "property_type": "apartment", "bedrooms": 2, "bathrooms": 2, "area_sqm": 110, "furnished": false}'::jsonb, false),
('real-estate-apartments', 2, '3 bedroom sea-view flat', 'شقة 3 غرف إطلالة بحر', 'For sale, 165 sqm, high floor, maid room.', 'للبيع، 165 متر، دور مرتفع، غرفة خادمة.', 145000.000, 'not_applicable', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{"listing_purpose": "sale", "property_type": "apartment", "bedrooms": 3, "bathrooms": 3, "area_sqm": 165, "furnished": false}'::jsonb, false),
('real-estate-apartments', 3, 'Furnished studio near the gulf', 'استوديو مفروش قرب البحر', 'Monthly rent, 48 sqm, AC, kitchen appliances.', 'إيجار شهري، 48 متر، تكييف، أجهزة مطبخ.', 220.000, 'not_applicable', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{"listing_purpose": "rent", "property_type": "apartment", "bedrooms": 0, "bathrooms": 1, "area_sqm": 48, "furnished": true}'::jsonb, false),
('real-estate-apartments', 4, 'Family apartment with elevator', 'شقة عائلية مع مصعد', 'For sale, 140 sqm, 3 beds, building has an elevator.', 'للبيع، 140 متر، 3 غرف، العمارة فيها مصعد.', 98000.000, 'not_applicable', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{"listing_purpose": "sale", "property_type": "apartment", "bedrooms": 3, "bathrooms": 2, "area_sqm": 140, "furnished": false}'::jsonb, false),
('real-estate-apartments', 5, 'Bright 1 bedroom rental', 'إيجار غرفة وصالة مضيء', '72 sqm, second floor, split AC, quiet side street.', '72 متر، الدور الثاني، تكييف سبليت، شارع هادئ.', 240.000, 'not_applicable', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{"listing_purpose": "rent", "property_type": "apartment", "bedrooms": 1, "bathrooms": 1, "area_sqm": 72, "furnished": false}'::jsonb, false),
('real-estate-apartments', 6, 'Duplex apartment for sale', 'دوبلكس للبيع', '210 sqm, 4 bedrooms, internal stairs, two parking bays.', '210 متر، 4 غرف، درج داخلي، موقفان.', 189000.000, 'not_applicable', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{"listing_purpose": "sale", "property_type": "apartment", "bedrooms": 4, "bathrooms": 3, "area_sqm": 210, "furnished": false}'::jsonb, false),
('real-estate-apartments', 7, 'Renovated 2 bedroom rental', 'إيجار غرفتين مجدد', '125 sqm, new kitchen, central AC, available next month.', '125 متر، مطبخ جديد، تكييف مركزي، متاح الشهر القادم.', 320.000, 'not_applicable', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{"listing_purpose": "rent", "property_type": "apartment", "bedrooms": 2, "bathrooms": 2, "area_sqm": 125, "furnished": true}'::jsonb, false),
('real-estate-apartments', 8, 'Investment flat near shops', 'شقة استثمار قرب الأسواق', 'For sale, 95 sqm, 2 beds, rented until spring.', 'للبيع، 95 متر، غرفتان، مؤجرة حتى الربيع.', 76000.000, 'not_applicable', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{"listing_purpose": "sale", "property_type": "apartment", "bedrooms": 2, "bathrooms": 1, "area_sqm": 95, "furnished": false}'::jsonb, false),
('real-estate-apartments', 9, 'Large corner apartment', 'شقة زاوية واسعة', 'For sale, 180 sqm, 3 beds, two balconies.', 'للبيع، 180 متر، 3 غرف، بلكونتان.', 168000.000, 'not_applicable', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{"listing_purpose": "sale", "property_type": "apartment", "bedrooms": 3, "bathrooms": 3, "area_sqm": 180, "furnished": false}'::jsonb, false),
('real-estate-apartments', 10, 'Compact bachelor rental', 'إيجار صغير للعزاب', '40 sqm studio, yearly contract, building has security.', 'استوديو 40 متر، عقد سنوي، حارس للعمارة.', 180.000, 'not_applicable', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{"listing_purpose": "rent", "property_type": "apartment", "bedrooms": 0, "bathrooms": 1, "area_sqm": 40, "furnished": true}'::jsonb, false),
('real-estate-villas', 1, '4 bedroom family villa', 'فيلا عائلية 4 غرف', 'For sale, 400 sqm built, maid room, small garden.', 'للبيع، 400 متر بناء، غرفة خادمة، حديقة صغيرة.', 275000.000, 'not_applicable', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{"listing_purpose": "sale", "property_type": "villa", "bedrooms": 4, "bathrooms": 4, "area_sqm": 400, "furnished": false}'::jsonb, false),
('real-estate-villas', 2, 'Corner villa with diwaniya', 'فيلا زاوية مع ديوانية', 'For sale, 520 sqm, separate diwaniya, two kitchens.', 'للبيع، 520 متر، ديوانية منفصلة، مطبخان.', 340000.000, 'not_applicable', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{"listing_purpose": "sale", "property_type": "villa", "bedrooms": 5, "bathrooms": 6, "area_sqm": 520, "furnished": false}'::jsonb, false),
('real-estate-villas', 3, 'Furnished villa for rent', 'فيلا مفروشة للإيجار', 'Monthly, 5 bedrooms, private pool, available furnished.', 'شهري، 5 غرف، مسبح خاص، مفروشة.', 1400.000, 'not_applicable', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{"listing_purpose": "rent", "property_type": "villa", "bedrooms": 5, "bathrooms": 5, "area_sqm": 450, "furnished": true}'::jsonb, false),
('real-estate-villas', 4, 'New villa on a 750 sqm plot', 'فيلا جديدة على أرض 750', 'For sale, never lived in, 6 bedrooms, elevator.', 'للبيع، لم تسكن، 6 غرف، مصعد.', 410000.000, 'not_applicable', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{"listing_purpose": "sale", "property_type": "villa", "bedrooms": 6, "bathrooms": 7, "area_sqm": 750, "furnished": false}'::jsonb, false),
('real-estate-villas', 5, 'Three bedroom rental villa', 'إيجار فيلا 3 غرف', 'Monthly, 280 sqm, courtyard, one year contract.', 'شهري، 280 متر، حوش، عقد سنة.', 950.000, 'not_applicable', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{"listing_purpose": "rent", "property_type": "villa", "bedrooms": 3, "bathrooms": 3, "area_sqm": 280, "furnished": false}'::jsonb, false),
('real-estate-villas', 6, 'Sea-side villa for sale', 'فيلا قريبة من الساحل', 'For sale, 600 sqm, 5 beds, driver room.', 'للبيع، 600 متر، 5 غرف، غرفة سائق.', 455000.000, 'not_applicable', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{"listing_purpose": "sale", "property_type": "villa", "bedrooms": 5, "bathrooms": 6, "area_sqm": 600, "furnished": false}'::jsonb, false),
('real-estate-villas', 7, 'Renovated classic villa', 'فيلا كلاسيكية مجددة', 'For sale, 360 sqm, new electrics, 4 bedrooms.', 'للبيع، 360 متر، كهرباء جديدة، 4 غرف.', 230000.000, 'not_applicable', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{"listing_purpose": "sale", "property_type": "villa", "bedrooms": 4, "bathrooms": 4, "area_sqm": 360, "furnished": false}'::jsonb, false),
('real-estate-villas', 8, 'Villa with basement', 'فيلا مع سرداب', 'For sale, basement diwaniya, 5 bedrooms, double garage.', 'للبيع، سرداب ديوانية، 5 غرف، كراج مزدوج.', 390000.000, 'not_applicable', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{"listing_purpose": "sale", "property_type": "villa", "bedrooms": 5, "bathrooms": 5, "area_sqm": 500, "furnished": false}'::jsonb, false),
('real-estate-villas', 9, 'Spacious rental with garden', 'إيجار واسع مع حديقة', 'Monthly, 4 bedrooms, garden, near a co-op.', 'شهري، 4 غرف، حديقة، قرب جمعية.', 1200.000, 'not_applicable', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{"listing_purpose": "rent", "property_type": "villa", "bedrooms": 4, "bathrooms": 4, "area_sqm": 380, "furnished": false}'::jsonb, false),
('real-estate-villas', 10, 'Exchange villa for an apartment', 'بدل فيلا مقابل شقة', 'Owner will discuss an exchange for a large apartment plus cash.', 'المالك يناقش البدل مقابل شقة كبيرة مع فرق.', 0.000, 'not_applicable', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{"listing_purpose": "exchange", "property_type": "villa", "bedrooms": 4, "bathrooms": 4, "area_sqm": 340, "furnished": false}'::jsonb, false),
('real-estate-land', 1, '400 sqm residential plot', 'أرض سكنية 400 متر', 'For sale, street 12 metres, residential zoning.', 'للبيع، شارع 12 متر، سكني.', 95000.000, 'not_applicable', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{"listing_purpose": "sale", "property_type": "land", "bedrooms": 0, "bathrooms": 0, "area_sqm": 400, "furnished": false}'::jsonb, false),
('real-estate-land', 2, '600 sqm corner land', 'أرض زاوية 600 متر', 'For sale, two streets, flat and ready to build.', 'للبيع، شارعين، مستوية وجاهزة للبناء.', 180000.000, 'not_applicable', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{"listing_purpose": "sale", "property_type": "land", "bedrooms": 0, "bathrooms": 0, "area_sqm": 600, "furnished": false}'::jsonb, false),
('real-estate-land', 3, '750 sqm investment plot', 'أرض استثمار 750 متر', 'For sale, near a main road, survey available.', 'للبيع، قرب شارع عام، مخطط مساحي متوفر.', 260000.000, 'not_applicable', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{"listing_purpose": "sale", "property_type": "land", "bedrooms": 0, "bathrooms": 0, "area_sqm": 750, "furnished": false}'::jsonb, false),
('real-estate-land', 4, '500 sqm inner plot', 'أرض داخلية 500 متر', 'For sale, quiet block, water and power nearby.', 'للبيع، قطعة هادئة، الماء والكهرباء قريبان.', 120000.000, 'not_applicable', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{"listing_purpose": "sale", "property_type": "land", "bedrooms": 0, "bathrooms": 0, "area_sqm": 500, "furnished": false}'::jsonb, false),
('real-estate-land', 5, '1000 sqm family land', 'أرض عائلية 1000 متر', 'For sale, wide frontage, suitable for a large villa.', 'للبيع، واجهة عريضة، تناسب فيلا كبيرة.', 320000.000, 'not_applicable', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{"listing_purpose": "sale", "property_type": "land", "bedrooms": 0, "bathrooms": 0, "area_sqm": 1000, "furnished": false}'::jsonb, false),
('real-estate-land', 6, '350 sqm compact plot', 'أرض صغيرة 350 متر', 'For sale, residential, easy access from the block entrance.', 'للبيع، سكني، دخول سهل من مدخل القطعة.', 78000.000, 'not_applicable', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{"listing_purpose": "sale", "property_type": "land", "bedrooms": 0, "bathrooms": 0, "area_sqm": 350, "furnished": false}'::jsonb, false),
('real-estate-land', 7, '450 sqm plot with survey', 'أرض 450 متر مع رفع مساحي', 'For sale, recent survey, clear boundaries.', 'للبيع، رفع حديث، حدود واضحة.', 110000.000, 'not_applicable', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{"listing_purpose": "sale", "property_type": "land", "bedrooms": 0, "bathrooms": 0, "area_sqm": 450, "furnished": false}'::jsonb, false),
('real-estate-land', 8, '800 sqm two-street land', 'أرض شارعين 800 متر', 'For sale, corner-style frontage, residential.', 'للبيع، واجهة على شارعين، سكني.', 240000.000, 'not_applicable', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{"listing_purpose": "sale", "property_type": "land", "bedrooms": 0, "bathrooms": 0, "area_sqm": 800, "furnished": false}'::jsonb, false),
('real-estate-land', 9, 'Exchange land for a villa', 'بدل أرض مقابل فيلا', '550 sqm plot offered for exchange against a finished villa.', 'أرض 550 متر للبدل مقابل فيلا جاهزة.', 0.000, 'not_applicable', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{"listing_purpose": "exchange", "property_type": "land", "bedrooms": 0, "bathrooms": 0, "area_sqm": 550, "furnished": false}'::jsonb, false),
('real-estate-land', 10, '300 sqm starter plot', 'أرض بداية 300 متر', 'For sale, smaller residential piece, level ground.', 'للبيع، قطعة سكنية أصغر، أرض مستوية.', 62000.000, 'not_applicable', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{"listing_purpose": "sale", "property_type": "land", "bedrooms": 0, "bathrooms": 0, "area_sqm": 300, "furnished": false}'::jsonb, false),
('real-estate-offices', 1, '40 sqm street office', 'مكتب 40 متر على الشارع', 'Monthly rent, ground floor, glass front, one bathroom.', 'إيجار شهري، أرضي، واجهة زجاج، حمام.', 250.000, 'not_applicable', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{"listing_purpose": "rent", "property_type": "office", "bedrooms": 0, "bathrooms": 1, "area_sqm": 40, "furnished": false}'::jsonb, false),
('real-estate-offices', 2, 'Fitted office for sale', 'مكتب مؤثث للبيع', '85 sqm, partitioned rooms, reception, parking.', '85 متر، قواطع، استقبال، موقف.', 65000.000, 'not_applicable', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{"listing_purpose": "sale", "property_type": "office", "bedrooms": 0, "bathrooms": 2, "area_sqm": 85, "furnished": true}'::jsonb, false),
('real-estate-offices', 3, 'Open-plan floor plate', 'مساحة مفتوحة للإيجار', 'Monthly, 160 sqm, raised floor, two meeting rooms.', 'شهري، 160 متر، أرضية مرتفعة، غرفتا اجتماع.', 700.000, 'not_applicable', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{"listing_purpose": "rent", "property_type": "office", "bedrooms": 0, "bathrooms": 2, "area_sqm": 160, "furnished": false}'::jsonb, false),
('real-estate-offices', 4, 'Small clinic-ready office', 'مكتب جاهز لعيادة صغيرة', 'Monthly, 60 sqm, washbasin, waiting corner.', 'شهري، 60 متر، مغسلة، زاوية انتظار.', 380.000, 'not_applicable', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{"listing_purpose": "rent", "property_type": "office", "bedrooms": 0, "bathrooms": 1, "area_sqm": 60, "furnished": false}'::jsonb, false),
('real-estate-offices', 5, 'Mezzanine showroom office', 'مكتب ميزانين مع معرض', 'Monthly, 200 sqm, street display, storage room.', 'شهري، 200 متر، واجهة عرض، مخزن.', 900.000, 'not_applicable', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{"listing_purpose": "rent", "property_type": "office", "bedrooms": 0, "bathrooms": 2, "area_sqm": 200, "furnished": false}'::jsonb, false),
('real-estate-offices', 6, 'Quiet upper-floor office', 'مكتب هادئ في دور علوي', 'Monthly, 55 sqm, elevator, shared pantry.', 'شهري، 55 متر، مصعد، بوفيه مشترك.', 280.000, 'not_applicable', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{"listing_purpose": "rent", "property_type": "office", "bedrooms": 0, "bathrooms": 1, "area_sqm": 55, "furnished": false}'::jsonb, false),
('real-estate-offices', 7, 'Owner-occupied office for sale', 'مكتب للبيع استخدام المالك', '110 sqm, three rooms, documents ready to view.', '110 متر، ثلاث غرف، الأوراق جاهزة للعرض.', 82000.000, 'not_applicable', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{"listing_purpose": "sale", "property_type": "office", "bedrooms": 0, "bathrooms": 2, "area_sqm": 110, "furnished": false}'::jsonb, false),
('real-estate-offices', 8, 'Shared desk in a serviced office', 'مكتب مشترك في مساحة مخدومة', 'Monthly, one desk, meeting room by booking, internet.', 'شهري، مكتب واحد، قاعة بالحجز، إنترنت.', 80.000, 'not_applicable', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{"listing_purpose": "rent", "property_type": "office", "bedrooms": 0, "bathrooms": 1, "area_sqm": 8, "furnished": true}'::jsonb, false),
('real-estate-offices', 9, 'Corner commercial office', 'مكتب تجاري على الزاوية', 'Monthly, 95 sqm, two entrances, signage allowed.', 'شهري، 95 متر، مدخلان، لوحة مسموحة.', 540.000, 'not_applicable', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{"listing_purpose": "rent", "property_type": "office", "bedrooms": 0, "bathrooms": 1, "area_sqm": 95, "furnished": false}'::jsonb, false),
('real-estate-offices', 10, 'Warehouse office combo', 'مكتب مع مستودع صغير', 'Monthly, 70 sqm office plus 40 sqm store.', 'شهري، 70 متر مكتب و40 متر مخزن.', 450.000, 'not_applicable', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{"listing_purpose": "rent", "property_type": "office", "bedrooms": 0, "bathrooms": 1, "area_sqm": 110, "furnished": false}'::jsonb, false),
('real-estate-chalets', 1, 'Beach chalet for sale', 'شاليه على البحر للبيع', '3 bedrooms, 220 sqm, shared beach access.', '3 غرف، 220 متر، وصول مشترك للشاطئ.', 185000.000, 'not_applicable', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{"listing_purpose": "sale", "property_type": "chalet", "bedrooms": 3, "bathrooms": 2, "area_sqm": 220, "furnished": true}'::jsonb, false),
('real-estate-chalets', 2, 'Weekend chalet rental', 'إيجار شاليه لنهاية الأسبوع', 'Two-night rent, 2 bedrooms, barbecue corner.', 'إيجار ليلتين، غرفتان، ركن شواء.', 80.000, 'not_applicable', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{"listing_purpose": "rent", "property_type": "chalet", "bedrooms": 2, "bathrooms": 1, "area_sqm": 120, "furnished": true}'::jsonb, false),
('real-estate-chalets', 3, 'Family chalet with pool', 'شاليه عائلي مع مسبح', 'For sale, private pool, 4 bedrooms, shaded yard.', 'للبيع، مسبح خاص، 4 غرف، حوش مظلل.', 240000.000, 'not_applicable', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{"listing_purpose": "sale", "property_type": "chalet", "bedrooms": 4, "bathrooms": 3, "area_sqm": 300, "furnished": false}'::jsonb, false),
('real-estate-chalets', 4, 'Compact chalet yearly rent', 'شاليه صغير إيجار سنوي', 'Monthly equivalent of a yearly contract, 2 beds.', 'قيمة شهرية لعقد سنوي، غرفتان.', 350.000, 'not_applicable', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{"listing_purpose": "rent", "property_type": "chalet", "bedrooms": 2, "bathrooms": 2, "area_sqm": 140, "furnished": true}'::jsonb, false),
('real-estate-chalets', 5, 'New chalet near the marina', 'شاليه جديد قرب المارينا', 'For sale, 3 beds, modern kitchen, parking.', 'للبيع، 3 غرف، مطبخ حديث، موقف.', 210000.000, 'not_applicable', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{"listing_purpose": "sale", "property_type": "chalet", "bedrooms": 3, "bathrooms": 2, "area_sqm": 180, "furnished": true}'::jsonb, false),
('real-estate-chalets', 6, 'Large gathering chalet', 'شاليه للمناسبات', 'Daily rent, majlis for 25, outdoor seating.', 'إيجار يومي، ديوانية لـ 25، جلسة خارجية.', 150.000, 'not_applicable', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{"listing_purpose": "rent", "property_type": "chalet", "bedrooms": 1, "bathrooms": 2, "area_sqm": 250, "furnished": true}'::jsonb, false),
('real-estate-chalets', 7, 'Two-storey chalet', 'شاليه دورين', 'For sale, 5 bedrooms, roof terrace.', 'للبيع، 5 غرف، تراس على السطح.', 265000.000, 'not_applicable', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{"listing_purpose": "sale", "property_type": "chalet", "bedrooms": 5, "bathrooms": 4, "area_sqm": 340, "furnished": false}'::jsonb, false),
('real-estate-chalets', 8, 'Quiet inland chalet', 'شاليه داخلي هادئ', 'Monthly rent, 3 bedrooms, no sea front.', 'إيجار شهري، 3 غرف، بدون واجهة بحر.', 420.000, 'not_applicable', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{"listing_purpose": "rent", "property_type": "chalet", "bedrooms": 3, "bathrooms": 2, "area_sqm": 200, "furnished": false}'::jsonb, false),
('real-estate-chalets', 9, 'Renovated wooden chalet', 'شاليه خشب مجدد', 'For sale, 2 bedrooms, new deck, storage.', 'للبيع، غرفتان، سطح خشب جديد، مخزن.', 155000.000, 'not_applicable', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{"listing_purpose": "sale", "property_type": "chalet", "bedrooms": 2, "bathrooms": 1, "area_sqm": 110, "furnished": true}'::jsonb, false),
('real-estate-chalets', 10, 'Exchange chalet for land', 'بدل شاليه مقابل أرض', 'Owner will discuss exchanging the chalet for residential land.', 'المالك يناقش بدل الشاليه بأرض سكنية.', 0.000, 'not_applicable', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{"listing_purpose": "exchange", "property_type": "chalet", "bedrooms": 3, "bathrooms": 2, "area_sqm": 190, "furnished": false}'::jsonb, false),
('electronics-phones', 1, 'iPhone 13 128GB', 'آيفون 13 سعة 128', 'Midnight, battery health 88 percent, with box.', 'أسود، صحة البطارية 88 بالمئة، مع العلبة.', 95.000, 'used', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{"brand": "Apple"}'::jsonb, true),
('electronics-phones', 2, 'Samsung Galaxy S22', 'سامسونج جالكسي S22', '128GB, phantom black, screen intact.', '128 جيجا، أسود، الشاشة سليمة.', 80.000, 'used', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{"brand": "Samsung"}'::jsonb, true),
('electronics-phones', 3, 'iPhone 14 Pro 256GB', 'آيفون 14 برو 256', 'Deep purple, battery 96 percent, AppleCare ended.', 'بنفسجي، البطارية 96 بالمئة.', 210.000, 'like_new', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{"brand": "Apple"}'::jsonb, true),
('electronics-phones', 4, 'Google Pixel 7', 'جوجل بيكسل 7', '128GB, unlocked, hazel colour.', '128 جيجا، مفتوح، لون بندقي.', 70.000, 'used', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{"brand": "Google"}'::jsonb, true),
('electronics-phones', 5, 'Xiaomi 13T', 'شاومي 13T', '256GB, dual SIM, charger included.', '256 جيجا، شريحتان، مع الشاحن.', 85.000, 'used', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{"brand": "Xiaomi"}'::jsonb, true),
('electronics-phones', 6, 'Samsung Galaxy A54', 'سامسونج جالكسي A54', '128GB, awesome lime, light scratches on the frame.', '128 جيجا، أخضر، خدوش خفيفة على الإطار.', 55.000, 'used', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{"brand": "Samsung"}'::jsonb, true),
('electronics-phones', 7, 'iPhone 12 64GB', 'آيفون 12 سعة 64', 'Blue, battery 84 percent, no face-id issues.', 'أزرق، البطارية 84 بالمئة، بصمة الوجه تعمل.', 60.000, 'used', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{"brand": "Apple"}'::jsonb, true),
('electronics-phones', 8, 'OnePlus 11', 'ون بلس 11', '256GB, titan black, used for three months.', '256 جيجا، أسود، استخدام ثلاثة أشهر.', 110.000, 'like_new', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{"brand": "OnePlus"}'::jsonb, true),
('electronics-phones', 9, 'Huawei P50 Pocket', 'هواوي P50 بوكيت', 'Foldable, white, hinge smooth, case included.', 'قابل للطي، أبيض، المفصل سلس، مع كفر.', 140.000, 'used', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{"brand": "Huawei"}'::jsonb, true),
('electronics-phones', 10, 'iPhone SE 2022', 'آيفون SE إصدار 2022', '64GB, workshop battery replacement, red.', '64 جيجا، بطارية مبدلة في الورشة، أحمر.', 45.000, 'refurbished', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{"brand": "Apple"}'::jsonb, true),
('electronics-computers', 1, 'MacBook Air M1 2020', 'ماك بوك إير M1 2020', '8GB RAM, 256GB SSD, battery cycle count 240.', '8 جيجا رام، 256 SSD، 240 دورة بطارية.', 280.000, 'used', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{"brand": "Apple"}'::jsonb, true),
('electronics-computers', 2, 'Dell XPS 13', 'ديل XPS 13', 'Intel i7, 16GB RAM, 512GB SSD.', 'انتل i7، 16 جيجا، 512 SSD.', 320.000, 'used', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{"brand": "Dell"}'::jsonb, true),
('electronics-computers', 3, 'Lenovo ThinkPad T14', 'لينوفو ثينك باد T14', 'Ryzen 5, 16GB, 256GB, business laptop.', 'رايزن 5، 16 جيجا، 256، لابتوب عمل.', 240.000, 'used', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{"brand": "Lenovo"}'::jsonb, true),
('electronics-computers', 4, 'iMac 24 inch M1', 'آي ماك 24 إنش M1', '8GB unified memory, blue, keyboard included.', 'ذاكرة 8، أزرق، مع الكيبورد.', 450.000, 'used', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{"brand": "Apple"}'::jsonb, true),
('electronics-computers', 5, 'HP Pavilion desktop', 'كمبيوتر مكتبي HP بافيليون', 'i5, 16GB, 1TB HDD plus 256 SSD, Windows installed.', 'i5، 16 جيجا، هارد 1 تيرا و SSD 256.', 180.000, 'used', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{"brand": "HP"}'::jsonb, true),
('electronics-computers', 6, 'Asus ROG gaming laptop', 'لابتوب أسوس ROG للألعاب', 'RTX 3060, 16GB, 512GB, 144Hz screen.', 'RTX 3060، 16 جيجا، شاشة 144 هرتز.', 520.000, 'used', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{"brand": "Asus"}'::jsonb, true),
('electronics-computers', 7, 'iPad Air 5 64GB', 'آيباد إير 5 سعة 64', 'Wi-Fi, space grey, with pencil-compatible screen.', 'واي فاي، رمادي، الشاشة تدعم القلم.', 160.000, 'like_new', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{"brand": "Apple"}'::jsonb, true),
('electronics-computers', 8, 'Microsoft Surface Laptop 4', 'مايكروسوفت سيرفس لابتوب 4', 'Ryzen 5, 8GB, 256GB, sandstone.', 'رايزن 5، 8 جيجا، 256، لون رملي.', 300.000, 'used', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{"brand": "Microsoft"}'::jsonb, true),
('electronics-computers', 9, 'Custom Ryzen desktop', 'تجميعة رايزن مكتبية', 'Ryzen 7, RTX 3070, 32GB RAM, 1TB SSD.', 'رايزن 7، RTX 3070، 32 جيجا، SSD 1 تيرا.', 390.000, 'used', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{"brand": "Custom"}'::jsonb, true),
('electronics-computers', 10, 'Lenovo IdeaPad student laptop', 'لينوفو آيديا باد للطلاب', 'i3, 8GB, 256GB SSD, new battery.', 'i3، 8 جيجا، 256 SSD، بطارية جديدة.', 140.000, 'refurbished', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{"brand": "Lenovo"}'::jsonb, true),
('electronics-tvs', 1, 'Samsung 55 inch QLED', 'تلفزيون سامسونج 55 QLED', '2022 model, 4K, one HDMI port slightly loose.', 'موديل 2022، 4K، منفذ HDMI فيه ليونة بسيطة.', 180.000, 'used', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{"brand": "Samsung"}'::jsonb, true),
('electronics-tvs', 2, 'LG 65 inch OLED', 'إل جي 65 أوليد', 'C1 series, 4K, wall mount included.', 'سلسلة C1، 4K، مع حامل الجدار.', 420.000, 'used', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{"brand": "LG"}'::jsonb, true),
('electronics-tvs', 3, 'Sony 50 inch 4K', 'سوني 50 إنش 4K', 'Google TV, remote, stand included.', 'جوجل تي في، ريموت، مع القاعدة.', 150.000, 'used', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{"brand": "Sony"}'::jsonb, true),
('electronics-tvs', 4, 'TCL 43 inch smart TV', 'تي سي إل 43 ذكي', 'Full HD smart TV, two HDMI ports.', 'ذكي فل HD، منفذا HDMI.', 70.000, 'used', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{"brand": "TCL"}'::jsonb, true),
('electronics-tvs', 5, 'Samsung soundbar Q600', 'ساوند بار سامسونج Q600', 'With subwoofer, used for six months.', 'مع صب ووفر، استخدام ستة أشهر.', 60.000, 'like_new', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{"brand": "Samsung"}'::jsonb, true),
('electronics-tvs', 6, 'Bose Solo 5 soundbar', 'ساوند بار بوز سولو 5', 'Dialogue mode, optical cable included.', 'وضع الحوار، مع كابل أوبتيكال.', 45.000, 'used', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{"brand": "Bose"}'::jsonb, true),
('electronics-tvs', 7, 'LG 32 inch bedroom TV', 'تلفزيون إل جي 32 للغرفة', 'HD ready, table stand, no smart apps.', 'HD، قاعدة طاولة، بدون تطبيقات.', 40.000, 'used', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{"brand": "LG"}'::jsonb, true),
('electronics-tvs', 8, 'Sony HT-S350 home theatre', 'مسرح منزلي سوني HT-S350', 'Soundbar and wireless subwoofer.', 'ساوند بار وصب لاسلكي.', 55.000, 'used', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{"brand": "Sony"}'::jsonb, true),
('electronics-tvs', 9, 'Hisense 75 inch ULED', 'هايسنس 75 ULED', '4K, 2023, original remote, no burn-in.', '4K، 2023، الريموت الأصلي.', 310.000, 'used', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{"brand": "Hisense"}'::jsonb, true),
('electronics-tvs', 10, 'Apple TV 4K 64GB', 'أبل تي في 4K سعة 64', 'Latest remote, ethernet adapter not included.', 'مع الريموت الجديد، بدون محول إيثرنت.', 35.000, 'like_new', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{"brand": "Apple"}'::jsonb, true),
('electronics-cameras', 1, 'Canon EOS 90D body', 'هيكل كانون EOS 90D', 'Shutter count 18,000, two batteries, strap.', 'عداد 18000، بطاريتان، حزام.', 320.000, 'used', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{"brand": "Canon"}'::jsonb, true),
('electronics-cameras', 2, 'Sony A6400 with 16-50', 'سوني A6400 مع عدسة 16-50', 'Mirrorless, 9,200 shots, black.', 'بدون مرآة، 9200 لقطة، أسود.', 410.000, 'used', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{"brand": "Sony"}'::jsonb, true),
('electronics-cameras', 3, 'Nikon D7500 kit', 'نيكون D7500 مع العدسة', '18-140mm lens, 22,000 shutter, bag included.', 'عدسة 18-140، عداد 22000، مع الحقيبة.', 360.000, 'used', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{"brand": "Nikon"}'::jsonb, true),
('electronics-cameras', 4, 'Fujifilm X-T30', 'فوجي فيلم X-T30', 'Silver, 15-45mm, film simulations loved.', 'فضي، عدسة 15-45.', 340.000, 'used', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{"brand": "Fujifilm"}'::jsonb, true),
('electronics-cameras', 5, 'GoPro Hero 11', 'جو برو هيرو 11', 'With two batteries and a chest mount.', 'مع بطاريتين وحامل صدر.', 120.000, 'like_new', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{"brand": "GoPro"}'::jsonb, true),
('electronics-cameras', 6, 'DJI Mini 3 drone', 'طائرة DJI ميني 3', 'Fly More kit, under 249 g, ND filters.', 'طقم فلاي مور، أقل من 249 غرام، فلاتر.', 280.000, 'used', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{"brand": "DJI"}'::jsonb, true),
('electronics-cameras', 7, 'Canon RF 50mm f1.8', 'عدسة كانون RF 50', 'STM lens, front and rear caps, no fungus.', 'عدسة STM، أغطية، بدون فطر.', 70.000, 'used', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{"brand": "Canon"}'::jsonb, true),
('electronics-cameras', 8, 'Sony ZV-1 vlogging camera', 'سوني ZV-1 للتصوير', 'Flip screen, grip, 4K video.', 'شاشة متحركة، قبضة، فيديو 4K.', 190.000, 'used', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{"brand": "Sony"}'::jsonb, true),
('electronics-cameras', 9, 'Godox TT685 flash', 'فلاش جودوكس TT685', 'Canon fit, with stand and pouch.', 'مناسب لكانون، مع قاعدة وجراب.', 40.000, 'used', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{"brand": "Godox"}'::jsonb, true),
('electronics-cameras', 10, 'Insta360 X3', 'إنستا 360 إكس 3', '360 camera, invisible selfie stick, 64GB card.', 'كاميرا 360، عصا سيلفي، كرت 64.', 150.000, 'like_new', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{"brand": "Insta360"}'::jsonb, true),
('electronics-gaming', 1, 'PlayStation 5 disc edition', 'بلايستيشن 5 نسخة الأقراص', 'With one controller and an HDMI cable.', 'مع يد وكابل HDMI.', 160.000, 'used', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{"brand": "Sony"}'::jsonb, true),
('electronics-gaming', 2, 'Xbox Series X', 'إكس بوكس سيريس X', '1TB, two controllers, no games.', '1 تيرا، يدان، بدون ألعاب.', 170.000, 'used', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{"brand": "Microsoft"}'::jsonb, true),
('electronics-gaming', 3, 'Nintendo Switch OLED', 'نينتندو سويتش أوليد', 'White, dock, joy-cons tight.', 'أبيض، القاعدة، الأذرع سليمة.', 110.000, 'like_new', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{"brand": "Nintendo"}'::jsonb, true),
('electronics-gaming', 4, 'PlayStation 4 Pro 1TB', 'بلايستيشن 4 برو 1 تيرا', 'Two DualShock controllers, quiet fan.', 'يدان، المروحة هادئة.', 70.000, 'used', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{"brand": "Sony"}'::jsonb, true),
('electronics-gaming', 5, 'Steam Deck 256GB', 'ستيم ديك 256', 'With carry case and a 64GB card.', 'مع الحقيبة وكرت 64.', 180.000, 'used', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{"brand": "Valve"}'::jsonb, true),
('electronics-gaming', 6, 'Logitech G29 wheel', 'دركسون لوجيتك G29', 'Wheel and pedals, PlayStation and PC.', 'دركسون ودواسات، بلايستيشن وكمبيوتر.', 85.000, 'used', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{"brand": "Logitech"}'::jsonb, true),
('electronics-gaming', 7, 'Razer BlackWidow keyboard', 'كيبورد ريزر بلاك ويدو', 'Green switches, Arabic and English legends.', 'سويتشات خضراء، حروف عربي وإنجليزي.', 35.000, 'used', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{"brand": "Razer"}'::jsonb, true),
('electronics-gaming', 8, 'Meta Quest 2 128GB', 'ميتا كويست 2 سعة 128', 'With elite strap and link cable.', 'مع حزام وكيبل وصل.', 90.000, 'used', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{"brand": "Meta"}'::jsonb, true),
('electronics-gaming', 9, 'Nintendo Switch Lite coral', 'سويتش لايت لون مرجاني', 'Handheld only, screen protector fitted.', 'محمول فقط، واقي شاشة مركب.', 65.000, 'used', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{"brand": "Nintendo"}'::jsonb, true),
('electronics-gaming', 10, 'PS5 DualSense controller', 'يد بلايستيشن 5', 'White, no stick drift, charging cable.', 'أبيض، بدون انحراف، مع الشاحن.', 18.000, 'like_new', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{"brand": "Sony"}'::jsonb, true),
('contracting-construction', 1, 'Block and concrete villa shell', 'هيكل فيلا طابوق وخرسانة', 'Labour and materials for a 400 sqm shell, site visit first.', 'عمل ومواد لهيكل 400 متر، بعد معاينة.', 18000.000, 'not_applicable', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, false),
('contracting-construction', 2, 'Foundation and columns package', 'باكدج قواعد وأعمدة', 'Residential plot, engineering drawings required.', 'أرض سكنية، يلزم مخطط هندسي.', 9500.000, 'not_applicable', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, false),
('contracting-construction', 3, 'Boundary wall construction', 'بناء سور خارجي', 'Block wall with paint, priced per a typical 40 metre run.', 'سور طابوق مع صبغ، سعر لمسافة نحو 40 متر.', 2200.000, 'not_applicable', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, false),
('contracting-construction', 4, 'Roof slab casting', 'صب سقف خرساني', 'One residential floor, pump and crew included.', 'دور سكني واحد، مع المضخة والعمالة.', 4500.000, 'not_applicable', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, false),
('contracting-construction', 5, 'Demolition of an old extension', 'هدم ملحق قديم', 'Single-storey extension, debris removal included.', 'ملحق دور واحد، مع رفع المخلفات.', 800.000, 'not_applicable', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, false),
('contracting-construction', 6, 'Steel staircase fabrication', 'درج حديد', 'Indoor steel stair with primer, site measure needed.', 'درج داخلي مع أساس دهان، بعد القياس.', 1600.000, 'not_applicable', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, false),
('contracting-construction', 7, 'Interlock driveway', 'أرضية انترلوك للموقف', 'Supply and lay for about 80 sqm, grey pavers.', 'توريد وتركيب لنحو 80 متر، لون رمادي.', 700.000, 'not_applicable', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, false),
('contracting-construction', 8, 'Room extension in the yard', 'غرفة إضافية في الحوش', 'One room with roof and window, finishing extra.', 'غرفة بسقف ونافذة، التشطيب منفصل.', 3500.000, 'not_applicable', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, false),
('contracting-construction', 9, 'Retaining edge for a garden', 'حافة حديقة خرسانية', 'Low concrete edge, about 25 metres.', 'حافة منخفضة لنحو 25 متر.', 450.000, 'not_applicable', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, false),
('contracting-construction', 10, 'Small shop mezzanine', 'ميزانين لمحل صغير', 'Steel mezzanine about 20 sqm, handrail included.', 'حديد نحو 20 متر، مع الدرابزين.', 2800.000, 'not_applicable', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, false),
('contracting-finishing', 1, 'Gypsum false ceiling', 'سقف جبسوم بورد', 'Living and dining, about 40 sqm, paint ready.', 'صالة وسفرة نحو 40 متر، جاهز للصبغ.', 650.000, 'not_applicable', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, false),
('contracting-finishing', 2, 'Interior paint for a flat', 'صبغ شقة داخلي', 'Three bedrooms, two coats, owner supplies the colour choice.', 'ثلاث غرف، وجهان، اللون حسب الاختيار.', 280.000, 'not_applicable', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, false),
('contracting-finishing', 3, 'Kitchen cabinet installation', 'تركيب خزائن مطبخ', 'Mid-range MDF, about 4 metres of run.', 'MDF متوسط، بطول نحو 4 متر.', 900.000, 'not_applicable', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, false),
('contracting-finishing', 4, 'Porcelain floor tiling', 'بلاط بورسلان للأرض', 'Supply and fix for about 60 sqm, 60 by 60 tiles.', 'توريد وتركيب لنحو 60 متر، مقاس 60 في 60.', 750.000, 'not_applicable', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, false),
('contracting-finishing', 5, 'Bathroom waterproofing and tile', 'عزل وبلاط حمام', 'One bathroom, membrane and wall tile.', 'حمام واحد، عازل وبلاط جدران.', 420.000, 'not_applicable', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, false),
('contracting-finishing', 6, 'Wallpaper hanging', 'تركيب ورق جدران', 'Two feature walls, paper supplied by the owner.', 'جداران، الورق من المالك.', 180.000, 'not_applicable', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, false),
('contracting-finishing', 7, 'Wooden door set', 'طقم أبواب خشب', 'Six internal doors with frames and handles.', 'ستة أبواب داخلية مع الحلق والمقابض.', 1100.000, 'not_applicable', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, false),
('contracting-finishing', 8, 'Marble window sills', 'جلسات رخام للنوافذ', 'Eight windows, polished edge.', 'ثماني نوافذ، حافة ملمعة.', 240.000, 'not_applicable', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, false),
('contracting-finishing', 9, 'Exterior texture paint', 'صبغ خارجي بروفايل', 'Front elevation of a two-storey house.', 'واجهة بيت دورين.', 520.000, 'not_applicable', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, false),
('contracting-finishing', 10, 'Built-in wardrobe', 'خزانة حائط', 'One bedroom wall, white MDF, soft-close hinges.', 'جدار غرفة، MDF أبيض، مفصلات هادئة.', 380.000, 'not_applicable', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, false),
('contracting-electrical', 1, 'Full house rewiring', 'تأسيس كهرباء بيت', 'Three bedrooms, new cables and a distribution board.', 'ثلاث غرف، كيابل ولوحة جديدة.', 1400.000, 'not_applicable', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, false),
('contracting-electrical', 2, 'Split AC electrical point', 'نقطة كهرباء لمكيف سبليت', 'One dedicated breaker and outdoor isolator.', 'قاطع مستقل وفاصل خارجي.', 25.000, 'not_applicable', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, false),
('contracting-electrical', 3, 'LED downlight package', 'طقم إنارات سقف', 'Twenty warm-white fittings, supply and install.', 'عشرون وحدة أبيض دافئ، توريد وتركيب.', 180.000, 'not_applicable', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, false),
('contracting-electrical', 4, 'Garden lighting', 'إنارة حديقة', 'Path lights and two wall uplights, low voltage.', 'إنارة ممر وإضاءتان جدارية.', 220.000, 'not_applicable', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, false),
('contracting-electrical', 5, 'Distribution board upgrade', 'تحديث لوحة الكهرباء', 'Replace an old board with labelled breakers.', 'استبدال لوحة قديمة بقواطع معنونة.', 160.000, 'not_applicable', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, false),
('contracting-electrical', 6, 'Chandelier installation', 'تركيب نجفة', 'One ceiling point, owner provides the fixture.', 'نقطة سقف واحدة، النجفة من المالك.', 30.000, 'not_applicable', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, false),
('contracting-electrical', 7, 'Shop sign power feed', 'تغذية كهرباء لوحة محل', 'Weatherproof feed to an existing sign.', 'تغذية مقاومة للجو للوحة موجودة.', 75.000, 'not_applicable', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, false),
('contracting-electrical', 8, 'EV-ready socket', 'فيش جاهز لشاحن سيارة', '32 amp outdoor socket on its own breaker.', 'فيش خارجي 32 أمبير على قاطع مستقل.', 90.000, 'not_applicable', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, false),
('contracting-electrical', 9, 'Emergency light set', 'طقم إنارة طوارئ', 'Four battery units for a small office.', 'أربع وحدات بطارية لمكتب صغير.', 45.000, 'not_applicable', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, false),
('contracting-electrical', 10, 'Ceiling fan replacement', 'تبديل مراوح سقف', 'Three fans, supply of standard 56 inch models.', 'ثلاث مراوح، مقاس 56 إنش.', 60.000, 'not_applicable', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, false),
('contracting-plumbing', 1, 'Bathroom mixer replacement', 'تبديل خلاط حمام', 'One mixer, owner chooses the model.', 'خلاط واحد، الموديل حسب الاختيار.', 18.000, 'not_applicable', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, false),
('contracting-plumbing', 2, 'Kitchen sink and trap', 'مجلى مطبخ مع الجلبة', 'Stainless single bowl, supply and fit.', 'ستانلس حوض واحد، توريد وتركيب.', 45.000, 'not_applicable', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, false),
('contracting-plumbing', 3, 'Water heater 50 litre', 'سخان 50 لتر', 'Supply and install, including the safety valve.', 'توريد وتركيب مع صمام الأمان.', 35.000, 'not_applicable', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, false),
('contracting-plumbing', 4, 'Blocked drain clearing', 'تسليك مجرى', 'One bathroom or kitchen line, same-day visit.', 'خط حمام أو مطبخ، زيارة في اليوم.', 15.000, 'not_applicable', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, false),
('contracting-plumbing', 5, 'Concealed shower set', 'خلاط شاور مخفي', 'Wall-concealed set, tiling by others.', 'طقم مخفي، البلاط من جهة ثانية.', 80.000, 'not_applicable', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, false),
('contracting-plumbing', 6, 'Roof water tank connection', 'توصيل تانك السطح', 'Float valve and feed line for one tank.', 'عوامة وخط تغذية لتانك واحد.', 55.000, 'not_applicable', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, false),
('contracting-plumbing', 7, 'Washing machine point', 'نقطة غسالة', 'Cold feed and drain for one machine.', 'ماء بارد وصرف لغسالة واحدة.', 20.000, 'not_applicable', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, false),
('contracting-plumbing', 8, 'Garden hose bib', 'حنفية حديقة', 'Outdoor bib with a shutoff inside.', 'حنفية خارجية مع قفل داخلي.', 12.000, 'not_applicable', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, false),
('contracting-plumbing', 9, 'Toilet suite replacement', 'تبديل كرسي الحمام', 'Close-coupled suite, old one removed.', 'طقم كامل، مع رفع القديم.', 40.000, 'not_applicable', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, false),
('contracting-plumbing', 10, 'Pump for weak pressure', 'مضخة ضغط الماء', 'Small booster pump for one flat.', 'مضخة صغيرة لشقة واحدة.', 70.000, 'not_applicable', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, false),
('contracting-materials', 1, 'White cement 20 bags', 'أسمنت أبيض 20 كيس', 'Local bags, pickup from the yard.', 'أكياس محلية، الاستلام من الساحة.', 25.000, 'new', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, true),
('contracting-materials', 2, 'Ceramic tile pallet', 'طبليات سيراميك', '60 by 60 beige, about 40 sqm, first grade.', '60 في 60 بيج، نحو 40 متر، درجة أولى.', 180.000, 'new', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, true),
('contracting-materials', 3, 'Steel rebar 12 mm', 'حديد تسليح 12 ملم', 'One ton, cut to site lengths on request.', 'طن واحد، قص حسب الطلب.', 210.000, 'new', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('contracting-materials', 4, 'Hollow block bundle', 'ربطة طابوق مفرغ', '20 cm blocks, one bundle, delivery inside Kuwait City extra.', 'طابوق 20 سم، ربطة، التوصيل داخل العاصمة إضافة.', 40.000, 'new', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('contracting-materials', 5, 'Ready-mix concrete 6 m', 'خرسانة جاهزة 6 متر', '25 mpa, pump not included.', 'قوة 25، المضخة غير مشمولة.', 160.000, 'new', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, true),
('contracting-materials', 6, 'Exterior emulsion paint', 'صبغ خارجي جالون', 'Four gallons, white base, tint on request.', 'أربعة جالون، أساس أبيض.', 18.000, 'new', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, true),
('contracting-materials', 7, 'PVC drainage pipes', 'مواسير صرف PVC', '4 inch pipes and fittings for one bathroom.', '4 إنش مع الوصلات لحمام واحد.', 30.000, 'new', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, true),
('contracting-materials', 8, 'Waterproof membrane roll', 'رول عازل مائي', 'One roll for a bathroom floor.', 'رول واحد لأرضية حمام.', 22.000, 'new', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, true),
('contracting-materials', 9, 'MDF sheet 18 mm', 'لوح MDF سماكة 18', 'White melamine, 122 by 244 cm.', 'ميلامين أبيض، 122 في 244.', 14.000, 'new', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('contracting-materials', 10, 'Interlock pavers grey', 'انترلوك رمادي', 'About 20 sqm, 6 cm thick.', 'نحو 20 متر، سماكة 6 سم.', 90.000, 'new', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('services-maintenance', 1, 'Split AC service', 'صيانة مكيف سبليت', 'Filter wash, gas check, one indoor unit.', 'غسل الفلتر وفحص الغاز لوحدة واحدة.', 12.000, 'not_applicable', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, false),
('services-maintenance', 2, 'Washing machine repair', 'إصلاح غسالة', 'Home visit, common drum and pump faults.', 'زيارة منزل، أعطال الحوض والمضخة الشائعة.', 15.000, 'not_applicable', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, false),
('services-maintenance', 3, 'Fridge not cooling', 'ثلاجة لا تبرد', 'Diagnosis at home, parts quoted separately.', 'فحص في البيت، القطع بسعر منفصل.', 18.000, 'not_applicable', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, false),
('services-maintenance', 4, 'Water heater element', 'تبديل هيتر السخان', 'Element replacement for a standard 50 litre tank.', 'هيتر لسخان 50 لتر المعتاد.', 10.000, 'not_applicable', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, false),
('services-maintenance', 5, 'Door lock change', 'تبديل قفل باب', 'One cylinder, keys cut on site.', 'سلندر واحد، قص المفاتيح في الموقع.', 8.000, 'not_applicable', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, false),
('services-maintenance', 6, 'Curtain rail fix', 'إصلاح سكة ستارة', 'Rehang a loose rail, up to 3 metres.', 'إعادة تثبيت سكة حتى 3 متر.', 7.000, 'not_applicable', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, false),
('services-maintenance', 7, 'Satellite dish alignment', 'ضبط طبق استقبال', 'One dish, receiver settings included.', 'طبق واحد مع ضبط الرسيفر.', 10.000, 'not_applicable', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, false),
('services-maintenance', 8, 'Wooden furniture tighten', 'شد أثاث خشب', 'Chairs and a table, glue and screws.', 'كراسي وطاولة، غراء وبراغي.', 20.000, 'not_applicable', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, false),
('services-maintenance', 9, 'Generator checkup', 'فحص مولد صغير', 'Home generator, oil and filter extra.', 'مولد منزلي، الزيت والفلتر إضافة.', 25.000, 'not_applicable', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, false),
('services-maintenance', 10, 'Glass window seal', 'إحكام نافذة زجاج', 'Reseal one leaking aluminium window.', 'إعادة عزل نافذة ألمنيوم تسرب.', 14.000, 'not_applicable', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, false),
('services-cleaning', 1, 'Apartment deep clean', 'تنظيف عميق لشقة', 'Two bedrooms, kitchen and bathrooms, about four hours.', 'غرفتان ومطبخ وحمامات، نحو أربع ساعات.', 35.000, 'not_applicable', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, false),
('services-cleaning', 2, 'Villa move-out clean', 'تنظيف فيلا بعد الإخلاء', 'Four bedrooms, inside cabinets, windows extra.', 'أربع غرف، داخل الخزائن، النوافذ إضافة.', 80.000, 'not_applicable', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, false),
('services-cleaning', 3, 'Sofa shampoo', 'غسيل كنب', 'One three-seat sofa, extraction machine.', 'كنبة ثلاثية، مكينة شفط.', 25.000, 'not_applicable', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, false),
('services-cleaning', 4, 'Carpet wash per room', 'غسيل سجاد للغرفة', 'One room up to 16 sqm, on site.', 'غرفة حتى 16 متر، في المكان.', 15.000, 'not_applicable', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, false),
('services-cleaning', 5, 'Office evening clean', 'تنظيف مكتب مساءً', 'Small office, desks, floors, and a pantry.', 'مكتب صغير، مكاتب وأرضية وبوفيه.', 30.000, 'not_applicable', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, false),
('services-cleaning', 6, 'Window cleaning inside', 'تنظيف زجاج من الداخل', 'Apartment windows, no high-rise rope work.', 'نوافذ شقة، بدون أعمال حبال للأبراج.', 20.000, 'not_applicable', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, false),
('services-cleaning', 7, 'Kitchen degrease', 'إزالة دهون المطبخ', 'Hob, hood filters, and cabinet fronts.', 'البوتجاز وفلاتر الشفاط وواجهات الخزائن.', 18.000, 'not_applicable', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, false),
('services-cleaning', 8, 'Post-paint dust clean', 'تنظيف غبار بعد الصبغ', 'Floors and surfaces after painters leave.', 'الأرض والأسطح بعد خروج الصباغين.', 28.000, 'not_applicable', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, false),
('services-cleaning', 9, 'Mattress sanitise', 'تعقيم مرتبة', 'One queen mattress, steam and vacuum.', 'مرتبة كوين، بخار وشفط.', 12.000, 'not_applicable', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, false),
('services-cleaning', 10, 'Chalet turnover clean', 'تنظيف شاليه بين الحجوزات', 'Two bedrooms, kitchen, and outdoor seating.', 'غرفتان ومطبخ والجلسة الخارجية.', 40.000, 'not_applicable', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, false),
('services-moving', 1, 'Studio move inside Kuwait', 'نقل استوديو داخل الكويت', 'One pickup, stairs up to two floors included.', 'نقلة واحدة، درج حتى دورين.', 25.000, 'not_applicable', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, false),
('services-moving', 2, 'Two bedroom home move', 'نقل بيت غرفتين', 'Boxes, sofa, and beds, one city to another.', 'كراتين وكنب وأسرة بين منطقتين.', 55.000, 'not_applicable', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, false),
('services-moving', 3, 'Villa move with packing', 'نقل فيلا مع التغليف', 'Packing materials, four bedrooms, one day.', 'مواد تغليف، أربع غرف، يوم واحد.', 120.000, 'not_applicable', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, false),
('services-moving', 4, 'Office desk relocation', 'نقل مكاتب شركة', 'Up to eight desks, evening slot.', 'حتى ثمانية مكاتب، فترة مسائية.', 70.000, 'not_applicable', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, false),
('services-moving', 5, 'Single appliance delivery', 'توصيل جهاز واحد', 'Fridge or washer within the same governorate.', 'ثلاجة أو غسالة داخل المحافظة.', 8.000, 'not_applicable', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, false),
('services-moving', 6, 'Piano move', 'نقل بيانو', 'Upright piano, two movers and blankets.', 'بيانو قائم، عاملان وبطانيات.', 40.000, 'not_applicable', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, false),
('services-moving', 7, 'Storage pickup', 'نقل لمستودع', 'A few boxes and one wardrobe to a store.', 'كراتين وخزانة إلى مخزن.', 30.000, 'not_applicable', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, false),
('services-moving', 8, 'Same-day small van', 'فان صغير في نفس اليوم', 'Two hours, city driving, driver helps load.', 'ساعتان داخل المدينة، السائق يساعد بالتحميل.', 18.000, 'not_applicable', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, false),
('services-moving', 9, 'Building materials haul', 'نقل مواد بناء خفيفة', 'Tiles or bags, one pickup, open pickup truck.', 'بلاط أو أكياس، نقلة واحدة، بيك أب.', 22.000, 'not_applicable', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, false),
('services-moving', 10, 'Student room move', 'نقل غرفة طالب', 'Bed, desk, and boxes, one trip.', 'سرير ومكتب وكراتين، مشوار واحد.', 15.000, 'not_applicable', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, false),
('services-events', 1, 'Majlis seating for 30', 'جلسة ديوانية لثلاثين', 'Floor sofas and cushions, one evening, pickup next day.', 'كنب أرضي ومساند، مساء واحد، السحب في اليوم التالي.', 80.000, 'not_applicable', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, false),
('services-events', 2, 'Birthday backdrop setup', 'تجهيز خلفية عيد ميلاد', 'Balloon arch and a name board, two hours on site.', 'قوس بالون ولوحة اسم، ساعتان في الموقع.', 45.000, 'not_applicable', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, false),
('services-events', 3, 'Coffee and dates station', 'ركن قهوة وتمر', 'For a small gathering, service for two hours.', 'لمناسبة صغيرة، خدمة ساعتين.', 60.000, 'not_applicable', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, false),
('services-events', 4, 'Sound system for a yard', 'صوت لحوش البيت', 'Two speakers and a microphone, evening hire.', 'سماعتان ومايك، إيجار مسائي.', 70.000, 'not_applicable', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, false),
('services-events', 5, 'Henna corner', 'ركن نقش حناء', 'One artist, three hours, designs discussed before.', 'فنانة واحدة، ثلاث ساعات، النقش يتفق مسبقاً.', 50.000, 'not_applicable', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, false),
('services-events', 6, 'Kids activity table', 'طاولة أنشطة أطفال', 'Colouring and simple games, two hours.', 'تلوين وألعاب بسيطة، ساعتان.', 40.000, 'not_applicable', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, false),
('services-events', 7, 'Floral entrance piece', 'تنسيق مدخل زهور', 'Fresh entrance arrangement for one event.', 'تنسيق مدخل طازج لمناسبة واحدة.', 90.000, 'not_applicable', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, false),
('services-events', 8, 'Outdoor lighting hire', 'إيجار إنارة خارجية', 'String lights for a yard, install and removal.', 'إنارة حبال للحوش، تركيب ورفع.', 55.000, 'not_applicable', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, false),
('services-events', 9, 'Buffet warmers hire', 'إيجار سخانات بوفيه', 'Four chafing dishes, one day, fuel included.', 'أربع سخانات، يوم واحد، مع الوقود.', 35.000, 'not_applicable', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, false),
('services-events', 10, 'Photography for two hours', 'تصوير ساعتين', 'One photographer, edited selection of 40 photos.', 'مصور واحد، مجموعة معدلة من 40 صورة.', 120.000, 'not_applicable', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, false),
('services-other', 1, 'Arabic document typing', 'طباعة مستندات عربية', 'Per visit, forms and a short letter.', 'للزيارة، نماذج وخطاب قصير.', 5.000, 'not_applicable', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, false),
('services-other', 2, 'Tailor home visit', 'خياط زيارة منزلية', 'Hemming and simple alterations, one basket of clothes.', 'تطويل وتعديل بسيط لسلة ملابس.', 8.000, 'not_applicable', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, false),
('services-other', 3, 'Car wash at home', 'غسيل سيارة في البيت', 'Exterior and vacuum, one sedan.', 'خارجي ومكنسة، سيدان واحدة.', 4.000, 'not_applicable', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, false),
('services-other', 4, 'Pet sitting one day', 'رعاية حيوان ليوم', 'Cat or small dog at the owner''s home, one daytime visit.', 'قطة أو كلب صغير في بيت المالك، زيارة نهارية.', 10.000, 'not_applicable', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, false),
('services-other', 5, 'Plant watering while away', 'سقاية نباتات أثناء السفر', 'Three visits in one week for balcony plants.', 'ثلاث زيارات في أسبوع لنباتات البلكونة.', 6.000, 'not_applicable', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, false),
('services-other', 6, 'Queue and paperwork errand', 'مراجعة معاملة بسيطة', 'One government or co-op errand, papers prepared by the owner.', 'مراجعة واحدة، الأوراق من صاحب الطلب.', 12.000, 'not_applicable', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, false),
('services-other', 7, 'Furniture assembly', 'تركيب أثاث جاهز', 'One wardrobe or bed from a flat pack.', 'خزانة أو سرير من كرتون جاهز.', 15.000, 'not_applicable', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, false),
('services-other', 8, 'Curtain stitching measure', 'قياس وستائر تفصيل', 'Measure and sew for one room, fabric extra.', 'قياس وخياطة لغرفة، القماش إضافة.', 25.000, 'not_applicable', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, false),
('services-other', 9, 'Key cutting and tag', 'نسخ مفاتيح', 'Two ordinary house keys, while you wait.', 'مفتاحان عاديان للبيت.', 2.000, 'not_applicable', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, false),
('services-other', 10, 'Phone screen fitting', 'تركيب شاشة جوال', 'Common models, part price extra if not in stock.', 'الموديلات الشائعة، سعر القطعة إضافة.', 15.000, 'not_applicable', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, false),
('camping-tents', 1, '4 person dome tent', 'خيمة قبة لأربعة', 'Polyester fly, used twice, carry bag included.', 'قماش بوليستر، استخدام مرتين، مع الحقيبة.', 25.000, 'used', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, true),
('camping-tents', 2, 'Family cabin tent 8 person', 'خيمة عائلية لثمانية', 'Tall cabin, two rooms, one seam repaired.', 'كابينة عالية، غرفتان، خياطة مصلحة.', 75.000, 'used', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, true),
('camping-tents', 3, 'Kuwaiti winter tent 5 by 5', 'خيمة شتوية 5 في 5', 'Cotton sides, metal frame, one season old.', 'جوانب قطن، هيكل حديد، موسم واحد.', 180.000, 'used', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('camping-tents', 4, 'Shade canopy 3 by 3', 'مظلة 3 في 3', 'Steel frame, beige canopy, pegs included.', 'هيكل حديد، قماش بيج، مع الأوتاد.', 20.000, 'like_new', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('camping-tents', 5, 'Rooftop tent for a pickup', 'خيمة سقف لبيك أب', 'Hard shell, fits a double cab, ladder included.', 'قشرة صلبة، تناسب غمارة مزدوجة، مع السلم.', 220.000, 'used', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, true),
('camping-tents', 6, 'Kids play tent', 'خيمة لعب أطفال', 'Indoor pop-up, washable floor.', 'داخلية سريعة، أرضية قابلة للغسل.', 8.000, 'used', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, true),
('camping-tents', 7, 'Toilet tent', 'خيمة دورة مياه', 'Privacy tent, no cassette toilet included.', 'خيمة خصوصية، بدون كرسي.', 18.000, 'used', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, true),
('camping-tents', 8, 'Beach sun shelter', 'مظلة شاطئ', 'UV fabric, sand pegs, carry sleeve.', 'قماش حاجب، أوتاد رمل، جراب.', 12.000, 'like_new', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, true),
('camping-tents', 9, 'Deluxe 6 person tent', 'خيمة ستة أشخاص', 'Aluminium poles, footprint sold with it.', 'أعمدة ألمنيوم، مع فرشة الأرض.', 95.000, 'used', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('camping-tents', 10, 'Majlis tent partition', 'قاطع خيمة ديوانية', 'Extra cotton wall for a 4 metre side.', 'جدار قطن إضافي لضلع 4 متر.', 40.000, 'used', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('camping-grills', 1, 'Round coal manqal', 'منقل فحم دائري', 'Steel, 45 cm, with a carry handle.', 'حديد، 45 سم، مع مقبض.', 12.000, 'used', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, true),
('camping-grills', 2, 'Rectangular family grill', 'منقل عائلي مستطيل', '70 cm, adjustable grill height, lid included.', '70 سم، ارتفاع قابل للضبط، مع الغطاء.', 28.000, 'used', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, true),
('camping-grills', 3, 'Gas camping stove two burner', 'دفة غاز عينين', 'Hose not included, burners tested.', 'بدون لاي، العيون مفحوصة.', 22.000, 'used', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('camping-grills', 4, 'Small tabletop manqal', 'منقل طاولة صغير', 'For kebabs, 30 cm, enamel coated.', 'للأسياخ، 30 سم، مطلي.', 8.000, 'like_new', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('camping-grills', 5, 'Offset smoker', 'مدخن أوفست', 'Home smoker, firebox and chamber, needs seasoning.', 'صندوق نار وحجرة، يحتاج تتبيل.', 80.000, 'used', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, true),
('camping-grills', 6, 'Foldable charcoal grill', 'منقل فحم قابل للطي', 'Suitable for a car boot, bag included.', 'يناسب شنطة السيارة، مع الحقيبة.', 18.000, 'used', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, true),
('camping-grills', 7, 'Skewer set stainless', 'طقم أسياخ ستانلس', 'Twelve flat skewers and a rest.', 'اثنا عشر سيخاً مع الحامل.', 6.000, 'new', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, true),
('camping-grills', 8, 'Cast iron griddle', 'صاج حديد زهر', 'For saj bread, 40 cm, seasoned.', 'لخبز الصاج، 40 سم، مدهون.', 15.000, 'used', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, true),
('camping-grills', 9, 'Electric indoor grill', 'شواية كهرباء داخلية', 'Table grill, drip tray, 1500 watt.', 'شواية طاولة، صينية، 1500 واط.', 20.000, 'used', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('camping-grills', 10, 'Fire pit bowl', 'وعاء نار للجلسة', 'Steel bowl, spark screen, 60 cm.', 'وعاء حديد، غطاء شرر، 60 سم.', 35.000, 'used', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('camping-outdoor', 1, 'Folding camping chairs pair', 'كرسيان تخييم قابلان للطي', 'Steel frame, cup holder, carry bag.', 'هيكل حديد، حامل كوب، حقيبة.', 14.000, 'used', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, true),
('camping-outdoor', 2, 'Aluminium camping table', 'طاولة تخييم ألمنيوم', '120 by 60 cm, height adjustable.', '120 في 60، ارتفاع قابل للضبط.', 18.000, 'used', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, true),
('camping-outdoor', 3, 'Plastic majlis floor sofas', 'كنب أرضي بلاستيك', 'Set of four with back cushions, beige.', 'طقم أربعة مع مساند، بيج.', 70.000, 'used', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('camping-outdoor', 4, 'Outdoor rug 3 by 4', 'سجادة خارجية 3 في 4', 'Polypropylene, sand colour, washable.', 'بولي بروبلين، لون رملي، تغسل.', 25.000, 'used', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('camping-outdoor', 5, 'Cooler box 45 litre', 'صندوق ثلج 45 لتر', 'Wheels and handle, latch works.', 'عجلات ومقبض، القفل يعمل.', 16.000, 'used', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, true),
('camping-outdoor', 6, 'Folding bench two seats', 'دنكة مقعدين', 'Wood slats, steel legs, for a tent side.', 'خشب وأرجل حديد، لجانب الخيمة.', 20.000, 'used', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, true),
('camping-outdoor', 7, 'Kids camping chairs', 'كراسي أطفال للتخييم', 'Pair, low height, bright fabric.', 'زوج، ارتفاع منخفض، قماش ملون.', 10.000, 'like_new', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, true),
('camping-outdoor', 8, 'Side awning poles', 'أعمدة مظلة جانبية', 'For a 2 metre extension, guy ropes included.', 'لتمديد مترين، مع الحبال.', 22.000, 'used', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, true),
('camping-outdoor', 9, 'Plastic storage crates', 'صناديق تخزين بلاستيك', 'Four stackable crates with lids.', 'أربعة صناديق تتراص مع أغطية.', 12.000, 'used', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('camping-outdoor', 10, 'Hammock with stand', 'أرجوحة مع الحامل', 'Cotton hammock, steel stand, for two.', 'قطن، حامل حديد، لشخصين.', 30.000, 'used', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('camping-gear', 1, 'LED camping lantern', 'فانوس تخييم LED', 'Rechargeable, warm and white modes.', 'يشحن، ضوء دافئ وأبيض.', 6.000, 'used', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, true),
('camping-gear', 2, 'Sleeping bag 5C', 'كيس نوم لحرارة 5', 'Synthetic fill, washed, stuff sack included.', 'حشو صناعي، مغسول، مع الكيس.', 12.000, 'used', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, true),
('camping-gear', 3, 'Self-inflating mattress', 'مرتبة تنفخ نفسها', 'Single, 5 cm, repair kit in the bag.', 'مفرد، 5 سم، عدة إصلاح في الحقيبة.', 18.000, 'used', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('camping-gear', 4, '20 litre water jerry', 'جركن ماء 20 لتر', 'Food-grade plastic, tap cap.', 'بلاستيك غذائي، غطاء بصنبور.', 5.000, 'used', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('camping-gear', 5, 'Headlamp pair', 'زوج كشافات رأس', 'USB rechargeable, red mode for night.', 'شحن USB، وضع أحمر.', 8.000, 'like_new', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, true),
('camping-gear', 6, 'Camping cook set', 'طقم قدور تخييم', 'Two pots and a pan, folding handles.', 'قدران ومقلاة، مقابض تطوى.', 15.000, 'used', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, true),
('camping-gear', 7, 'Folding shovel', 'مجرفة قابلة للطي', 'Steel head, for sand pegs and fire pits.', 'رأس حديد، للأوتاد وحفر النار.', 7.000, 'used', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, true),
('camping-gear', 8, 'Power bank 20000 mAh', 'بطارية متنقلة 20000', 'Two USB ports, for lanterns and phones.', 'منفذان USB، للفوانيس والجوال.', 9.000, 'used', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, true),
('camping-gear', 9, 'Windshield for a stove', 'صاد للريح للدفة', 'Aluminium panels, packs flat.', 'ألواح ألمنيوم، تطوى مسطحة.', 4.000, 'new', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('camping-gear', 10, 'First aid pouch', 'جراب إسعاف أولي', 'Basic bandages and antiseptic, sealed.', 'ضمادات ومعقم، مغلف.', 6.000, 'new', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('sports-fitness', 1, 'Adjustable dumbbell pair', 'دمبلز قابلة للتعديل', 'Each handle up to 24 kg, stand included.', 'كل مقبض حتى 24 كغ، مع الحامل.', 45.000, 'used', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, true),
('sports-fitness', 2, 'Treadmill foldable', 'جهاز مشي قابل للطي', '1.5 hp, speed to 12 km/h, needs a wipe down.', '1.5 حصان، حتى 12 كم، يحتاج تنظيف.', 180.000, 'used', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, true),
('sports-fitness', 3, 'Olympic barbell 20 kg', 'بار أولمبي 20 كغ', 'Chrome, 2.2 m, clips included.', 'كروم، 2.2 متر، مع القفلات.', 40.000, 'used', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('sports-fitness', 4, 'Spin bike', 'دراجة سبين', 'Magnetic resistance, screen works.', 'مقاومة مغناطيس، الشاشة تعمل.', 90.000, 'used', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('sports-fitness', 5, 'Yoga mat and blocks', 'سجادة يوغا وبلوكات', '6 mm mat, two blocks, strap.', 'سماكة 6 ملم، بلوكان وحزام.', 8.000, 'like_new', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, true),
('sports-fitness', 6, 'Adjustable bench', 'بنش قابل للتعديل', 'Incline and flat, 150 kg rating.', 'مائل ومسطح، تحمل 150 كغ.', 35.000, 'used', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, true),
('sports-fitness', 7, 'Kettlebell set', 'طقم كيتل بيل', '8, 12, and 16 kg, cast iron.', '8 و12 و16 كغ، حديد زهر.', 30.000, 'used', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, true),
('sports-fitness', 8, 'Rowing machine', 'جهاز تجديف', 'Magnetic, rail is straight, monitor included.', 'مغناطيسي، السكة مستقيمة، مع الشاشة.', 150.000, 'used', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, true),
('sports-fitness', 9, 'Resistance band kit', 'طقم أحبال مقاومة', 'Five bands, handles, door anchor.', 'خمسة أحبال، مقابض وتثبيت باب.', 6.000, 'new', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('sports-fitness', 10, 'Punching bag 30 kg', 'كيس ملاكمة 30 كغ', 'Filled, chain and ceiling mount not included.', 'معبأ، السلسلة والتثبيت غير مشمولين.', 25.000, 'used', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('sports-bicycles', 1, 'Giant Escape hybrid', 'جاينت إسكيب هجين', 'Size M, 21 speed, city tyres.', 'مقاس M، 21 سرعة، إطارات مدينة.', 80.000, 'used', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, true),
('sports-bicycles', 2, 'Trek Marlin 5', 'تريك مارلن 5', 'Hardtail, 27.5 wheels, size M/L.', 'هاردتيل، عجلات 27.5، مقاس متوسط.', 140.000, 'used', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, true),
('sports-bicycles', 3, 'Specialized Sirrus', 'سبيشلايزد سيرس', 'Fitness bike, hydraulic brakes, size L.', 'دراجة لياقة، فرامل زيت، مقاس L.', 160.000, 'used', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('sports-bicycles', 4, 'Kids 20 inch bicycle', 'دراجة أطفال 20 إنش', 'Training wheels removed, bell included.', 'بدون عجلات مساعدة، مع جرس.', 25.000, 'used', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('sports-bicycles', 5, 'Folding bicycle 20 inch', 'دراجة قابلة للطي 20', 'Six speed, for a flat, carry bag.', '6 سرعات، للشقة، مع الحقيبة.', 70.000, 'used', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, true),
('sports-bicycles', 6, 'Road bike aluminium', 'دراجة طريق ألمنيوم', 'Shimano Sora, size 54, recently serviced.', 'شيمانو سورا، مقاس 54، صيانة حديثة.', 220.000, 'used', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, true),
('sports-bicycles', 7, 'BMX street bike', 'دراجة BMX', '20 inch, gyro brakes, black.', '20 إنش، فرامل جايرو، أسود.', 55.000, 'used', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, true),
('sports-bicycles', 8, 'Electric commuter bike', 'دراجة كهرباء للتنقل', '36 volt, about 40 km range, charger included.', '36 فولت، مدى نحو 40 كم، مع الشاحن.', 450.000, 'used', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, true),
('sports-bicycles', 9, 'Mountain bike 26 inch', 'دراجة جبلية 26', 'Front suspension, 21 speed, size M.', 'تعليق أمامي، 21 سرعة، مقاس M.', 60.000, 'used', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('sports-bicycles', 10, 'Kids balance bike', 'دراجة توازن للأطفال', '12 inch, no pedals, for ages about three to five.', '12 إنش، بدون دواسات.', 15.000, 'like_new', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('sports-teams', 1, 'Football size 5', 'كرة قدم مقاس 5', 'Match ball, lightly used on artificial turf.', 'كرة مباريات، استخدام خفيف على الثيل.', 6.000, 'like_new', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, true),
('sports-teams', 2, 'Portable football goal', 'مرمى كرة متنقل', 'One goal, 3 by 2 metres, net included.', 'مرمى واحد 3 في 2، مع الشبكة.', 35.000, 'used', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, true),
('sports-teams', 3, 'Basketball size 7', 'كرة سلة مقاس 7', 'Indoor outdoor, grip still good.', 'داخل وخارج، المسك جيد.', 8.000, 'used', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('sports-teams', 4, 'Volleyball set', 'طقم كرة طائرة', 'Ball and a portable net for a yard.', 'كرة وشبكة متنقلة للحوش.', 20.000, 'used', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('sports-teams', 5, 'Table tennis table', 'طاولة تنس طاولة', 'Folds, net and four bats.', 'تطوى، شبكة وأربع مضارب.', 70.000, 'used', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, true),
('sports-teams', 6, 'Cricket bat Kashmir willow', 'مضرب كريكيت', 'Adult size, grip replaced, no cracks.', 'مقاس كبار، قبضة جديدة، بدون شقوق.', 18.000, 'used', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, true),
('sports-teams', 7, 'Team bibs set of 12', 'صدريات فريق 12', 'Six red and six blue, adult.', 'ستة أحمر وستة أزرق، كبار.', 10.000, 'new', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, true),
('sports-teams', 8, 'Badminton rackets pair', 'مضربا بادمنتون', 'With a tube of shuttlecocks.', 'مع علبة كرات ريشة.', 12.000, 'used', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, true),
('sports-teams', 9, 'Handball size 3', 'كرة يد مقاس 3', 'Official size for men, pumped.', 'مقاس الرجال، منفوخة.', 7.000, 'used', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('sports-teams', 10, 'Cones and ladder drill set', 'أقماع وسلم تدريب', 'Twenty cones and a 4 metre ladder.', 'عشرون قمعاً وسلم 4 متر.', 9.000, 'new', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('sports-water', 1, 'Adult life jacket', 'سترة نجاة للكبار', 'Buoyancy aid, size L, buckle works.', 'مقاس L، الإبزيم يعمل.', 12.000, 'used', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, true),
('sports-water', 2, 'Snorkel mask and fins', 'نظارة غطس وزعانف', 'Tempered mask, fins size 42-44.', 'نظارة مقواة، زعانف 42-44.', 15.000, 'used', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, true),
('sports-water', 3, 'Stand-up paddle board', 'لوح تجديف واقف', '10 foot inflatable, pump and leash.', '10 قدم قابل للنفخ، منفاخ وحبل.', 120.000, 'used', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('sports-water', 4, 'Bodyboard 42 inch', 'لوح بدن 42 إنش', 'With a coiled leash, for beach days.', 'مع حبل، لأيام الشاطئ.', 20.000, 'used', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('sports-water', 5, 'Kayak sit-on two person', 'كاياك لشخصين', 'Plastic, two paddles, no trailer.', 'بلاستيك، مجدافان، بدون مقطورة.', 180.000, 'used', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, true),
('sports-water', 6, 'Kids swim vest', 'سترة سباحة أطفال', 'Size for about 4 to 6 years.', 'مناسبة لنحو 4 إلى 6 سنوات.', 8.000, 'like_new', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, true),
('sports-water', 7, 'Fishing rod combo', 'طقم صنارة صيد', '7 foot rod and a spinning reel, line spooled.', 'صنارة 7 قدم وبكرة، الخيط مركّب.', 35.000, 'used', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, true),
('sports-water', 8, 'Dry bag 20 litre', 'كيس ضد الماء 20 لتر', 'Roll top, for a boat day.', 'قفل لفة، ليوم القارب.', 6.000, 'new', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, true),
('sports-water', 9, 'Water shoes size 43', 'حذاء ماء مقاس 43', 'Quick dry, for rocky shores.', 'يجف سريعاً، للشواطئ الصخرية.', 5.000, 'used', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('sports-water', 10, 'Inflatable ring for kids', 'عجلة نفخ للأطفال', 'Not a life jacket, pool use with an adult.', 'ليست سترة نجاة، للمسبح مع بالغ.', 4.000, 'new', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('animals-cats', 1, 'Adult local shorthair cat', 'قطة محلية بالغة قصيرة الشعر', 'Neutered male, about 2 years, litter trained, adoption.', 'ذكر معقم، نحو سنتين، متعود الرمل، للتبني.', 0.000, 'not_applicable', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{"animal_type": "Domestic shorthair", "age_months": 24}'::jsonb, false),
('animals-cats', 2, 'Female kitten 4 months', 'قطة صغيرة 4 أشهر', 'Local mix, vaccinated once, playful.', 'خليط محلي، تطعيم واحد، مرحة.', 20.000, 'not_applicable', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{"animal_type": "Domestic kitten", "age_months": 4}'::jsonb, false),
('animals-cats', 3, 'British shorthair male', 'بريتيش شورت هير ذكر', 'Blue colour, 8 months, papers from the breeder visit.', 'لون أزرق، 8 أشهر، أوراق من زيارة المربي.', 80.000, 'not_applicable', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{"animal_type": "British shorthair", "age_months": 8}'::jsonb, false),
('animals-cats', 4, 'Adult female for a quiet home', 'قطة بالغة لبيت هادئ', 'About 3 years, spayed, prefers indoors.', 'نحو 3 سنوات، معقمة، تفضل الداخل.', 0.000, 'not_applicable', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{"animal_type": "Domestic shorthair", "age_months": 36}'::jsonb, false),
('animals-cats', 5, 'Two bonded kittens', 'قطتان مرتبطتان', 'Siblings, 5 months, should stay together.', 'أشقاء، 5 أشهر، يفضل بقاؤهما معاً.', 30.000, 'not_applicable', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{"animal_type": "Domestic kittens", "age_months": 5}'::jsonb, false),
('animals-cats', 6, 'Persian mix adult', 'خليط فارسي بالغ', 'Long hair, 18 months, needs weekly brushing.', 'شعر طويل، 18 شهراً، يحتاج تمشيطاً أسبوعياً.', 40.000, 'not_applicable', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{"animal_type": "Persian mix", "age_months": 18}'::jsonb, false),
('animals-cats', 7, 'Ginger male kitten', 'قط أشقر صغير', '6 months, healthy appetite, litter trained.', '6 أشهر، شهيته جيدة، متعود الرمل.', 15.000, 'not_applicable', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{"animal_type": "Domestic shorthair", "age_months": 6}'::jsonb, false),
('animals-cats', 8, 'Senior cat companion', 'قطة كبيرة للرفقة', 'About 8 years, calm, indoor only.', 'نحو 8 سنوات، هادئة، داخلية فقط.', 0.000, 'not_applicable', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{"animal_type": "Domestic shorthair", "age_months": 96}'::jsonb, false),
('animals-cats', 9, 'Black female kitten', 'قطة سوداء صغيرة', '3 months, first vaccine done.', '3 أشهر، التطعيم الأول تم.', 15.000, 'not_applicable', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{"animal_type": "Domestic kitten", "age_months": 3}'::jsonb, false),
('animals-cats', 10, 'Tabby male 1 year', 'قط مخطط سنة', 'Neutered, good with a calm dog.', 'معقم، ينسجم مع كلب هادئ.', 10.000, 'not_applicable', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{"animal_type": "Tabby", "age_months": 12}'::jsonb, false),
('animals-dogs', 1, 'Local mix puppy', 'جرو خليط محلي', 'About 3 months, first vaccine, adoption to a home with a yard.', 'نحو 3 أشهر، تطعيم أول، لبيت فيه حوش.', 0.000, 'not_applicable', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{"animal_type": "Local mix", "age_months": 3}'::jsonb, false),
('animals-dogs', 2, 'Labrador male 2 years', 'لابرادور ذكر سنتان', 'Yellow, basic sit and stay, needs daily walks.', 'أصفر، يعرف الجلوس، يحتاج مشياً يومياً.', 150.000, 'not_applicable', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{"animal_type": "Labrador", "age_months": 24}'::jsonb, false),
('animals-dogs', 3, 'Pomeranian female', 'بوميرانيا أنثى', '8 months, lives indoors, grooming needed.', '8 أشهر، داخلية، تحتاج عناية بالشعر.', 120.000, 'not_applicable', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{"animal_type": "Pomeranian", "age_months": 8}'::jsonb, false),
('animals-dogs', 4, 'German shepherd adolescent', 'جيرمن شيبرد صغير', '10 months, family raised, not for guarding only.', '10 أشهر، تربي في بيت، ليس للحراسة فقط.', 200.000, 'not_applicable', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{"animal_type": "German shepherd", "age_months": 10}'::jsonb, false),
('animals-dogs', 5, 'Adult saluki mix', 'خليط سلوقي بالغ', 'About 4 years, lean, needs space to run.', 'نحو 4 سنوات، يحتاج مساحة للجري.', 0.000, 'not_applicable', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{"animal_type": "Saluki mix", "age_months": 48}'::jsonb, false),
('animals-dogs', 6, 'Maltese male', 'مالتيز ذكر', '1 year, apartment suitable, coat is white.', 'سنة، مناسب للشقة، شعر أبيض.', 180.000, 'not_applicable', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{"animal_type": "Maltese", "age_months": 12}'::jsonb, false),
('animals-dogs', 7, 'Beagle female', 'بيغل أنثى', '14 months, food motivated, leash trained.', '14 شهراً، تتجاوب مع الأكل، متعودة الحبل.', 160.000, 'not_applicable', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{"animal_type": "Beagle", "age_months": 14}'::jsonb, false),
('animals-dogs', 8, 'Small mixed terrier', 'ترير خليط صغير', '2 years, 6 kg, good with children who are calm.', 'سنتان، 6 كغ، مع أطفال هادئين.', 40.000, 'not_applicable', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{"animal_type": "Terrier mix", "age_months": 24}'::jsonb, false),
('animals-dogs', 9, 'Golden retriever puppy', 'جرو جولدن ريتريفر', '4 months, second vaccine booked, parents seen.', '4 أشهر، التطعيم الثاني محجوز، الوالدان شوهدوا.', 250.000, 'not_applicable', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{"animal_type": "Golden retriever", "age_months": 4}'::jsonb, false),
('animals-dogs', 10, 'Senior small dog', 'كلب صغير كبير السن', 'About 9 years, teeth cleaned, quiet companion.', 'نحو 9 سنوات، أسنانه نظفت، رفيق هادئ.', 0.000, 'not_applicable', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{"animal_type": "Small mix", "age_months": 108}'::jsonb, false),
('animals-birds', 1, 'Pair of budgerigars', 'زوج بادجي', 'Blue and green, about 8 months, cage extra.', 'أزرق وأخضر، نحو 8 أشهر، القفص منفصل.', 8.000, 'not_applicable', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{"animal_type": "Budgerigar", "age_months": 8}'::jsonb, false),
('animals-birds', 2, 'Cockatiel male', 'كوكتيل ذكر', 'Lutino, 1 year, hand tame, whistles.', 'لوتينو، سنة، أليف، يصفر.', 15.000, 'not_applicable', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{"animal_type": "Cockatiel", "age_months": 12}'::jsonb, false),
('animals-birds', 3, 'Canary singer', 'كناري مغرد', 'Male, yellow, about 10 months.', 'ذكر، أصفر، نحو 10 أشهر.', 12.000, 'not_applicable', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{"animal_type": "Canary", "age_months": 10}'::jsonb, false),
('animals-birds', 4, 'Zebra finch pair', 'زوج فينش', 'Suitable for a flight cage, 6 months.', 'لقفص طيران، 6 أشهر.', 6.000, 'not_applicable', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{"animal_type": "Zebra finch", "age_months": 6}'::jsonb, false),
('animals-birds', 5, 'Lovebird peach faced', 'طيور الحب', 'Single bird, 14 months, needs company or time.', 'طائر واحد، 14 شهراً، يحتاج رفقة أو وقت.', 18.000, 'not_applicable', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{"animal_type": "Lovebird", "age_months": 14}'::jsonb, false),
('animals-birds', 6, 'Homming pigeon pair', 'زوج حمام زاجل', 'Racing loft birds, about 1 year, rings on.', 'حمام سباق، نحو سنة، بحلقات.', 20.000, 'not_applicable', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{"animal_type": "Homing pigeon", "age_months": 12}'::jsonb, false),
('animals-birds', 7, 'Java sparrow pair', 'زوج عصفور جاوة', 'Captive bred, 9 months, quiet.', 'تربية أسر، 9 أشهر، هادئ.', 25.000, 'not_applicable', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{"animal_type": "Java sparrow", "age_months": 9}'::jsonb, false),
('animals-birds', 8, 'Cockatiel grey female', 'كوكتيل رمادية', '7 months, parent raised, healthy appetite.', '7 أشهر، تربية الأهل، شهيتها جيدة.', 12.000, 'not_applicable', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{"animal_type": "Cockatiel", "age_months": 7}'::jsonb, false),
('animals-birds', 9, 'Budgie young male', 'بادجي ذكر صغير', '3 months, green, learning to step up.', '3 أشهر، أخضر، يتعلم الصعود على الإصبع.', 4.000, 'not_applicable', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{"animal_type": "Budgerigar", "age_months": 3}'::jsonb, false),
('animals-birds', 10, 'Diamond dove pair', 'زوج يمام ماسي', 'Small doves, 11 months, need a wide cage.', 'يمام صغير، 11 شهراً، يحتاج قفصاً عريضاً.', 14.000, 'not_applicable', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{"animal_type": "Diamond dove", "age_months": 11}'::jsonb, false),
('animals-livestock', 1, 'Najdi sheep ewe', 'نعجة نجدية', 'About 18 months, for a private yard, papers of origin with the seller visit.', 'نحو 18 شهراً، لحوش خاص.', 80.000, 'not_applicable', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{"animal_type": "Najdi sheep", "age_months": 18}'::jsonb, false),
('animals-livestock', 2, 'Local goat doe', 'عنزة محلية', 'In milk, about 2 years, halter trained.', 'حلوب، نحو سنتين، متعودة الرسن.', 55.000, 'not_applicable', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{"animal_type": "Local goat", "age_months": 24}'::jsonb, false),
('animals-livestock', 3, 'Awassi ram lamb', 'خروف عواسي', 'About 8 months, suitable for rearing.', 'نحو 8 أشهر، للتربية.', 70.000, 'not_applicable', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{"animal_type": "Awassi sheep", "age_months": 8}'::jsonb, false),
('animals-livestock', 4, 'Pair of laying hens', 'دجاجتان بياضتان', 'About 7 months, brown eggs, coop not included.', 'نحو 7 أشهر، بيض بني، القن غير مشمول.', 8.000, 'not_applicable', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{"animal_type": "Laying hen", "age_months": 7}'::jsonb, false),
('animals-livestock', 5, 'Young male goat', 'تيس صغير', 'About 6 months, disbudded, friendly.', 'نحو 6 أشهر، أليف.', 40.000, 'not_applicable', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{"animal_type": "Goat", "age_months": 6}'::jsonb, false),
('animals-livestock', 6, 'Sheep with lamb', 'نعجة مع حمل', 'Ewe about 3 years and a 1 month lamb.', 'نعجة نحو 3 سنوات وحمل شهر.', 120.000, 'not_applicable', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{"animal_type": "Sheep with lamb", "age_months": 36}'::jsonb, false),
('animals-livestock', 7, 'Dairy goat saanen mix', 'ماعز حليب خليط سانين', 'About 20 months, milking once a day.', 'نحو 20 شهراً، حليب مرة في اليوم.', 90.000, 'not_applicable', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{"animal_type": "Saanen mix goat", "age_months": 20}'::jsonb, false),
('animals-livestock', 8, 'Rooster and two hens', 'ديك ودجاجتان', 'Local breed, about 1 year, for a farm yard.', 'سلالة محلية، نحو سنة، لحوش مزرعة.', 12.000, 'not_applicable', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{"animal_type": "Local chicken", "age_months": 12}'::jsonb, false),
('animals-livestock', 9, 'Weaned lamb', 'حمل مفطوم', 'About 4 months, eating feed, male.', 'نحو 4 أشهر، يأكل العلف، ذكر.', 45.000, 'not_applicable', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{"animal_type": "Lamb", "age_months": 4}'::jsonb, false),
('animals-livestock', 10, 'Pair of rabbits', 'زوج أرانب', 'About 5 months, hutch not included, for a shaded yard.', 'نحو 5 أشهر، القفص غير مشمول، لحوش مظلل.', 10.000, 'not_applicable', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{"animal_type": "Rabbit", "age_months": 5}'::jsonb, false),
('animals-supplies', 1, 'Cat tree 120 cm', 'شجرة قطط 120 سم', 'Sisal posts, one perch loose but usable.', 'أعمدة خيش، ركن فيه ليونة بسيطة.', 18.000, 'used', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, true),
('animals-supplies', 2, 'Dog crate large', 'قفص كلب كبير', 'For a labrador size, tray included.', 'يناسب اللابرادور، مع الصينية.', 25.000, 'used', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, true),
('animals-supplies', 3, 'Bird cage flight', 'قفص طيور عريض', '90 cm wide, perches, no birds inside.', 'عرض 90 سم، مجاثم، فارغ.', 30.000, 'used', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('animals-supplies', 4, 'Cat litter 20 kg', 'رمل قطط 20 كغ', 'Clumping bentonite, sealed bag.', 'بنتونيت يتكتل، الكيس مقفل.', 4.000, 'new', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('animals-supplies', 5, 'Dog bed medium', 'سرير كلب متوسط', 'Washable cover, 70 cm.', 'غطاء يغسل، 70 سم.', 8.000, 'used', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, true),
('animals-supplies', 6, 'Automatic feeder', 'وعاء طعام تلقائي', 'Two meals, for cats or small dogs.', 'وجبتان، للقطط أو الكلاب الصغيرة.', 12.000, 'used', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, true),
('animals-supplies', 7, 'Hay bale for goats', 'بالة تبن للماعز', 'One small bale, pickup only.', 'بالة صغيرة، استلام فقط.', 3.000, 'new', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, true),
('animals-supplies', 8, 'Leather dog leash', 'حبل كلب جلد', '1.5 metre, brass clip.', '1.5 متر، مشبك نحاس.', 5.000, 'like_new', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, true),
('animals-supplies', 9, 'Seed mix for budgies', 'خلطة بذور للبادجي', '2 kg bag, unopened.', 'كيس 2 كغ، غير مفتوح.', 2.000, 'new', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('animals-supplies', 10, 'Stainless water bowl', 'وعاء ماء ستانلس', '2 litre, non-slip base.', '2 لتر، قاعدة لا تنزلق.', 3.000, 'new', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('fashion-clothing', 1, 'Men white thobe', 'ثوب رجالي أبيض', 'Kuwaiti cut, size 56, worn twice.', 'قصة كويتية، مقاس 56، لبس مرتين.', 12.000, 'like_new', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{"audience": "men", "size": "56"}'::jsonb, true),
('fashion-clothing', 2, 'Women black abaya', 'عباية نسائية سوداء', 'Nida fabric, plain, length 56.', 'قماش ندا، سادة، طول 56.', 18.000, 'like_new', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{"audience": "women", "size": "56"}'::jsonb, true),
('fashion-clothing', 3, 'Men winter bisht', 'بشت شتوي رجالي', 'Brown, size 58, light wear on the edge.', 'بني، مقاس 58، استخدام خفيف على الطرف.', 45.000, 'used', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{"audience": "men", "size": "58"}'::jsonb, true),
('fashion-clothing', 4, 'Cotton shirt slim', 'قميص قطن ضيق', 'Light blue, size M, no stains.', 'أزرق فاتح، مقاس M، بدون بقع.', 6.000, 'used', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{"audience": "men", "size": "M"}'::jsonb, true),
('fashion-clothing', 5, 'Linen dress', 'فستان لنن', 'Beige, size S, summer weight.', 'بيج، مقاس S، خفيف للصيف.', 15.000, 'like_new', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{"audience": "women", "size": "S"}'::jsonb, true),
('fashion-clothing', 6, 'Kids school trousers', 'بنطلون مدرسي أطفال', 'Navy, age 8, two pairs, tags on.', 'كحلي، عمر 8، قطعتان، بالتيكت.', 3.000, 'new', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{"audience": "kids", "size": "8 years"}'::jsonb, true),
('fashion-clothing', 7, 'Unisex hoodie', 'هودي للجنسين', 'Grey, size L, washed.', 'رمادي، مقاس L، مغسول.', 8.000, 'used', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{"audience": "unisex", "size": "L"}'::jsonb, true),
('fashion-clothing', 8, 'Men jeans dark', 'جينز رجالي غامق', 'Size 34, straight, no rips.', 'مقاس 34، مستقيم، بدون تمزيق.', 7.000, 'used', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{"audience": "men", "size": "34"}'::jsonb, true),
('fashion-clothing', 9, 'Women knit cardigan', 'كارديغان نسائي', 'Camel, size M, one button replaced.', 'جملي، مقاس M، زر مبدل.', 9.000, 'used', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{"audience": "women", "size": "M"}'::jsonb, true),
('fashion-clothing', 10, 'Kids cotton set', 'طقم قطن أطفال', 'Age 5, two colours, summer.', 'عمر 5، لونان، صيفي.', 5.000, 'new', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{"audience": "kids", "size": "5 years"}'::jsonb, true),
('fashion-shoes', 1, 'Men leather sandals', 'نعال جلد رجالي', 'Size 43, brown, soles even.', 'مقاس 43، بني، النعل مستو.', 8.000, 'used', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{"audience": "men", "size": "43"}'::jsonb, true),
('fashion-shoes', 2, 'Women block heels', 'كعب نسائي عريض', 'Black, size 38, worn to one event.', 'أسود، مقاس 38، لمناسبة واحدة.', 12.000, 'like_new', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{"audience": "women", "size": "38"}'::jsonb, true),
('fashion-shoes', 3, 'Running shoes men', 'حذاء جري رجالي', 'Size 44, grey, about 200 km.', 'مقاس 44، رمادي، نحو 200 كم.', 18.000, 'used', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{"audience": "men", "size": "44"}'::jsonb, true),
('fashion-shoes', 4, 'Kids school shoes', 'حذاء مدرسة أطفال', 'Black, size 32, boxed.', 'أسود، مقاس 32، في العلبة.', 6.000, 'new', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{"audience": "kids", "size": "32"}'::jsonb, true),
('fashion-shoes', 5, 'Women sneakers white', 'سنيكرز نسائي أبيض', 'Size 39, cleaned, light sole wear.', 'مقاس 39، منظف، اهتراء خفيف.', 14.000, 'used', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{"audience": "women", "size": "39"}'::jsonb, true),
('fashion-shoes', 6, 'Men formal oxford', 'حذاء رسمي رجالي', 'Black leather, size 42, polished.', 'جلد أسود، مقاس 42، ملمع.', 20.000, 'used', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{"audience": "men", "size": "42"}'::jsonb, true),
('fashion-shoes', 7, 'Unisex slides', 'شباشب للجنسين', 'Size 41, navy, indoor outdoor.', 'مقاس 41، كحلي.', 5.000, 'like_new', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{"audience": "unisex", "size": "41"}'::jsonb, true),
('fashion-shoes', 8, 'Women flats gold', 'فلات ذهبي نسائي', 'Size 37, for occasions, insoles intact.', 'مقاس 37، للمناسبات.', 10.000, 'used', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{"audience": "women", "size": "37"}'::jsonb, true),
('fashion-shoes', 9, 'Kids trainers', 'حذاء رياضي أطفال', 'Size 30, velcro, washed.', 'مقاس 30، لاصق، مغسول.', 7.000, 'used', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{"audience": "kids", "size": "30"}'::jsonb, true),
('fashion-shoes', 10, 'Men desert boots', 'بوت رجالي', 'Suede sand, size 43, resoled once.', 'شمواه رملي، مقاس 43، نعل تبدل مرة.', 22.000, 'used', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{"audience": "men", "size": "43"}'::jsonb, true),
('fashion-bags', 1, 'Women tote leather', 'حقيبة توت جلد', 'Tan, fits a laptop 13 inch, lining clean.', 'بني، تناسب لابتوب 13، البطانة نظيفة.', 25.000, 'used', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{"audience": "women", "size": "one size"}'::jsonb, true),
('fashion-bags', 2, 'Men messenger bag', 'حقيبة كتف رجالية', 'Canvas, brown, laptop sleeve.', 'قماش، بني، جيب لابتوب.', 18.000, 'used', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{"audience": "men", "size": "one size"}'::jsonb, true),
('fashion-bags', 3, 'Kids backpack school', 'شنطة مدرسة أطفال', 'Navy, one main pocket, name tag empty.', 'كحلي، جيب رئيسي.', 6.000, 'like_new', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{"audience": "kids", "size": "one size"}'::jsonb, true),
('fashion-bags', 4, 'Evening clutch', 'كلاتش سهرة', 'Black, chain strap, for small occasions.', 'أسود، سلسلة، للمناسبات الصغيرة.', 12.000, 'used', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{"audience": "women", "size": "one size"}'::jsonb, true),
('fashion-bags', 5, 'Travel duffel', 'حقيبة سفر', '40 litre, black, one wheel scuff.', '40 لتراً، أسود، خدش بسيط على العجلة.', 20.000, 'used', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{"audience": "unisex", "size": "40L"}'::jsonb, true),
('fashion-bags', 6, 'Crossbody small', 'حقيبة كروس صغيرة', 'Olive, adjustable strap.', 'زيتي، حزام قابل للضبط.', 9.000, 'like_new', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{"audience": "women", "size": "one size"}'::jsonb, true),
('fashion-bags', 7, 'Diaper backpack', 'شنطة حفاضات', 'Grey, insulated pocket, wiped clean.', 'رمادي، جيب عازل، منظفة.', 15.000, 'used', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{"audience": "unisex", "size": "one size"}'::jsonb, true),
('fashion-bags', 8, 'Laptop sleeve 15 inch', 'جراب لابتوب 15', 'Neoprene, black, tags on.', 'نيوبرين، أسود.', 5.000, 'new', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{"audience": "unisex", "size": "15 inch"}'::jsonb, true),
('fashion-bags', 9, 'Woven straw bag', 'حقيبة قش', 'Summer tote, natural colour.', 'صيفي، لون طبيعي.', 8.000, 'used', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{"audience": "women", "size": "one size"}'::jsonb, true),
('fashion-bags', 10, 'Gym duffel small', 'شنطة رياضة صغيرة', 'Shoe compartment, black.', 'جيب حذاء، أسود.', 7.000, 'used', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{"audience": "unisex", "size": "one size"}'::jsonb, true),
('fashion-kids', 1, 'Boys thobe age 8', 'ثوب أولاد عمر 8', 'White, Eid wear, one outing.', 'أبيض، لبس عيد مرة.', 8.000, 'like_new', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{"audience": "kids", "size": "8 years"}'::jsonb, true),
('fashion-kids', 2, 'Girls dress age 6', 'فستان بنت عمر 6', 'Pink cotton, washed, no stains.', 'قطن وردي، مغسول.', 7.000, 'used', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{"audience": "kids", "size": "6 years"}'::jsonb, true),
('fashion-kids', 3, 'Baby romper set', 'طقم رومبر للرضيع', '0 to 3 months, three pieces, cotton.', '0 إلى 3 أشهر، ثلاث قطع.', 5.000, 'new', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{"audience": "kids", "size": "0-3 months"}'::jsonb, true),
('fashion-kids', 4, 'Kids winter jacket', 'جاكيت شتوي أطفال', 'Age 7, navy, hood, zipper works.', 'عمر 7، كحلي، سحاب سليم.', 10.000, 'used', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{"audience": "kids", "size": "7 years"}'::jsonb, true),
('fashion-kids', 5, 'School polo shirts', 'قمصان بولو مدرسية', 'Age 9, white, pack of three.', 'عمر 9، أبيض، ثلاث قطع.', 4.000, 'new', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{"audience": "kids", "size": "9 years"}'::jsonb, true),
('fashion-kids', 6, 'Girls abaya age 10', 'عباية بنت عمر 10', 'Black, simple trim.', 'سوداء، حافة بسيطة.', 9.000, 'like_new', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{"audience": "kids", "size": "10 years"}'::jsonb, true),
('fashion-kids', 7, 'Boys shorts set', 'طقم شورت أولاد', 'Age 5, two colours, summer.', 'عمر 5، لونان.', 6.000, 'used', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{"audience": "kids", "size": "5 years"}'::jsonb, true),
('fashion-kids', 8, 'Soft baby blanket', 'بطانية رضيع ناعمة', 'Cotton, cream, washed once.', 'قطن، كريمي.', 4.000, 'like_new', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{"audience": "kids", "size": "baby"}'::jsonb, true),
('fashion-kids', 9, 'Kids raincoat', 'معطف مطر أطفال', 'Age 6, yellow, reflective strip.', 'عمر 6، أصفر، شريط عاكس.', 5.000, 'used', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{"audience": "kids", "size": "6 years"}'::jsonb, true),
('fashion-kids', 10, 'Pyjama set age 4', 'بيجامة عمر 4', 'Cotton, two pairs, tags on.', 'قطن، قطعتان.', 3.000, 'new', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{"audience": "kids", "size": "4 years"}'::jsonb, true),
('fashion-accessories', 1, 'Men silver ring', 'خاتم فضة رجالي', 'Size 20 mm, simple band, hallmarked.', 'مقاس 20 ملم، سادة.', 8.000, 'used', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{"audience": "men", "size": "20mm"}'::jsonb, true),
('fashion-accessories', 2, 'Women pearl earrings', 'أقراط لؤلؤ', 'Studs, gift box, worn once.', 'دبوس، علبة، لبس مرة.', 15.000, 'like_new', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{"audience": "women", "size": "one size"}'::jsonb, true),
('fashion-accessories', 3, 'Leather belt brown', 'حزام جلد بني', 'Size 34, brass buckle.', 'مقاس 34، إبزيم نحاس.', 6.000, 'used', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{"audience": "men", "size": "34"}'::jsonb, true),
('fashion-accessories', 4, 'Silk scarf', 'وشاح حرير', '90 cm, cream and gold.', '90 سم، كريمي وذهبي.', 10.000, 'used', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{"audience": "women", "size": "90cm"}'::jsonb, true),
('fashion-accessories', 5, 'Kids hair clips set', 'طقم مشابك شعر', 'Twelve pieces, mixed colours.', 'اثنتا عشرة قطعة.', 2.000, 'new', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{"audience": "kids", "size": "one size"}'::jsonb, true),
('fashion-accessories', 6, 'Sunglasses unisex', 'نظارة شمس', 'UV lens, black frame, case included.', 'عدسة حاجبة، إطار أسود.', 12.000, 'used', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{"audience": "unisex", "size": "one size"}'::jsonb, true),
('fashion-accessories', 7, 'Wristwatch steel', 'ساعة يد ستانلس', 'Quartz, 40 mm, new battery.', 'كوارتز، 40 ملم، بطارية جديدة.', 25.000, 'used', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{"audience": "men", "size": "40mm"}'::jsonb, true),
('fashion-accessories', 8, 'Beaded bracelet', 'سوار خرز', 'Handmade, adjustable cord.', 'يدوي، حبل قابل للضبط.', 4.000, 'new', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{"audience": "women", "size": "adjustable"}'::jsonb, true),
('fashion-accessories', 9, 'Cap cotton navy', 'قبعة قطن كحلي', 'Adjustable, washed.', 'قابلة للضبط، مغسولة.', 3.000, 'used', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{"audience": "unisex", "size": "one size"}'::jsonb, true),
('fashion-accessories', 10, 'Wallet bifold', 'محفظة طيتين', 'Brown leather, card slots intact.', 'جلد بني، جيوب البطاقات سليمة.', 7.000, 'used', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{"audience": "men", "size": "one size"}'::jsonb, true),
('gifts-flowers', 1, 'Rose bouquet 20 stems', 'باقة ورد 20 غصناً', 'Red roses, wrapped, same-day if ordered early.', 'ورد أحمر، تغليف، في نفس اليوم إذا طلب مبكراً.', 12.000, 'new', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, true),
('gifts-flowers', 2, 'White lily vase', 'فاز زنبق أبيض', 'Six stems in a glass vase.', 'ستة أغصان في فاز زجاج.', 18.000, 'new', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, true),
('gifts-flowers', 3, 'Mixed seasonal bouquet', 'باقة موسمية مشكلة', 'Roses and greens, about 15 stems.', 'ورد وخضار، نحو 15 غصناً.', 15.000, 'new', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('gifts-flowers', 4, 'Baby breath bunch', 'حزمة جبسيوفيلا', 'White, loose wrap, for a table.', 'أبيض، تغليف بسيط، للطاولة.', 6.000, 'new', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('gifts-flowers', 5, 'Sunflower wrap', 'لفة دوار الشمس', 'Five blooms, kraft paper.', 'خمس زهرات، ورق كرافت.', 10.000, 'new', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, true),
('gifts-flowers', 6, 'Orchid plant', 'نبتة أوركيد', 'One spike, ceramic pot.', 'سنبلة واحدة، حوض سيراميك.', 14.000, 'new', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, true),
('gifts-flowers', 7, 'Tulip bunch', 'حزمة توليب', 'Ten stems, mixed pink and white, in season.', 'عشرة أغصان، وردي وأبيض.', 16.000, 'new', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, true),
('gifts-flowers', 8, 'Desk succulent', 'نبتة مكتبية صغيرة', 'Small pot, easy care.', 'حوض صغير، عناية سهلة.', 5.000, 'new', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, true),
('gifts-flowers', 9, 'Flower box square', 'علبة ورد مربعة', 'Roses in a box, card included.', 'ورد في علبة، مع بطاقة.', 22.000, 'new', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('gifts-flowers', 10, 'Greenery garland', 'إكليل أخضر', 'One metre, for a doorway.', 'متر واحد، لمدخل.', 8.000, 'new', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('gifts-occasions', 1, 'Eid sweet tray', 'صينية حلويات عيد', 'Assorted baklava and maamoul, serves about ten.', 'بقلاوة ومعمول مشكل، تكفي نحو عشرة.', 18.000, 'new', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, true),
('gifts-occasions', 2, 'New baby gift set', 'طقم هدية مولود', 'Blanket, bib, and a small toy, neutral colours.', 'بطانية ومريلة ولعبة، ألوان محايدة.', 25.000, 'new', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, true),
('gifts-occasions', 3, 'Graduation frame', 'برواز تخرج', 'A4 frame, navy mat, no photo.', 'برواز A4، حافة كحلي.', 8.000, 'new', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('gifts-occasions', 4, 'Wedding favour boxes', 'علب توزيعات زواج', 'Twenty small boxes, almonds extra.', 'عشرون علبة صغيرة، اللوز إضافة.', 30.000, 'new', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('gifts-occasions', 5, 'Ramadan lantern décor', 'فانوس رمضان للديكور', 'Metal, 30 cm, battery candle not included.', 'معدن، 30 سم.', 7.000, 'new', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, true),
('gifts-occasions', 6, 'Birthday cupcake box', 'علبة كب كيك', 'Six vanilla cupcakes, name on a topper.', 'ستة فانيلا، اسم على الزينة.', 10.000, 'new', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, true),
('gifts-occasions', 7, 'Housewarming basket', 'سلة بيت جديد', 'Coffee, dates, and two mugs.', 'قهوة وتمر وكوبان.', 28.000, 'new', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, true),
('gifts-occasions', 8, 'Teacher appreciation set', 'طقم شكر للمعلمة', 'Notebook, pen, and a small plant.', 'دفتر وقلم ونبتة صغيرة.', 12.000, 'new', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, true),
('gifts-occasions', 9, 'Condolence dates box', 'علبة تمر للمواساة', 'Premium dates, plain wrap, card optional.', 'تمر فاخر، تغليف بسيط.', 9.000, 'new', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('gifts-occasions', 10, 'National day mini flags', 'أعلام صغيرة لليوم الوطني', 'Pack of twelve hand flags.', 'اثنا عشر علماً يدوياً.', 4.000, 'new', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('gifts-personalized', 1, 'Engraved pen', 'قلم محفور', 'Metal pen, one line of a name.', 'قلم معدن، سطر اسم واحد.', 8.000, 'new', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, true),
('gifts-personalized', 2, 'Name necklace', 'سلسلة باسم', 'Silver colour, one first name, Latin or Arabic.', 'لون فضة، اسم أول، لاتيني أو عربي.', 20.000, 'new', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, true),
('gifts-personalized', 3, 'Printed mug', 'كوب مطبوع', 'Ceramic, one photo or a short phrase.', 'سيراميك، صورة أو عبارة قصيرة.', 4.000, 'new', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('gifts-personalized', 4, 'Wooden name sign', 'لوحة اسم خشب', 'Nursery size, painted, one name.', 'مقاس غرفة طفل، اسم واحد.', 15.000, 'new', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('gifts-personalized', 5, 'Embroidered towel', 'منشفة مطرزة', 'Initials, cotton, one piece.', 'أحرف أولى، قطن.', 6.000, 'new', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, true),
('gifts-personalized', 6, 'Custom phone case', 'كفر جوال حسب الطلب', 'Common phone models, one image.', 'موديلات شائعة، صورة واحدة.', 5.000, 'new', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, true),
('gifts-personalized', 7, 'Leather key fob', 'حلقة مفاتيح جلد', 'Stamped initials, brown.', 'أحرف مختومة، بني.', 7.000, 'new', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, true),
('gifts-personalized', 8, 'Star map print', 'طباعة خريطة نجوم', 'A date and a city, A4 unframed.', 'تاريخ ومدينة، A4 بدون برواز.', 12.000, 'new', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, true),
('gifts-personalized', 9, 'Kids name puzzle', 'بازل اسم الطفل', 'Wood, up to eight letters.', 'خشب، حتى ثمانية حروف.', 9.000, 'new', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('gifts-personalized', 10, 'Calligraphy card', 'بطاقة خط', 'One Arabic phrase, hand lettered.', 'عبارة عربية، خط يد.', 3.000, 'new', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('gifts-sets', 1, 'Coffee gift set', 'طقم هدية قهوة', 'Dallah-style cups, cardamom, and dates.', 'فناجيل، هيل، وتمر.', 16.000, 'new', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, true),
('gifts-sets', 2, 'Skincare mini set', 'طقم عناية صغير', 'Cleanser, cream, and a balm, sealed.', 'غسول وكريم وبلسم، مغلف.', 22.000, 'new', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, true),
('gifts-sets', 3, 'Tea sampler box', 'علبة عينات شاي', 'Six tins, black and herbal.', 'ستة علب، أسود وأعشاب.', 11.000, 'new', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('gifts-sets', 4, 'Bakhoor and burner', 'بخور ومبخرة', 'Small electric burner and two packets.', 'مبخرة كهرباء صغيرة وكيسين.', 14.000, 'new', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('gifts-sets', 5, 'Stationery gift box', 'علبة قرطاسية هدية', 'Notebook, pens, and clips.', 'دفتر وأقلام ومشابك.', 9.000, 'new', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, true),
('gifts-sets', 6, 'Chocolate tower', 'برج شوكولاتة', 'Assorted boxed chocolates, about 400 g.', 'مشكل، نحو 400 غرام.', 18.000, 'new', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, true),
('gifts-sets', 7, 'Baby care hamper', 'سلة عناية بالمولود', 'Lotion, towel, and a soft toy.', 'لوشن ومنشفة ولعبة طرية.', 24.000, 'new', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, true),
('gifts-sets', 8, 'Men grooming set', 'طقم عناية رجالي', 'Beard oil, comb, and a soap.', 'زيت لحية ومشط وصابون.', 19.000, 'new', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, true),
('gifts-sets', 9, 'Spice gift tins', 'علب بهارات هدية', 'Four Kuwait pantry spices.', 'أربع بهارات للمطبخ.', 10.000, 'new', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('gifts-sets', 10, 'Candle trio', 'ثلاث شموع', 'Oud, cotton, and citrus, soy wax.', 'عود وقطن وحمضيات، شمع صويا.', 13.000, 'new', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('furniture-living', 1, 'Three seat fabric sofa', 'كنبة قماش ثلاثية', 'Beige, no tears, cushions included.', 'بيج، بدون تمزق، مع الوسائد.', 80.000, 'used', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{"material": "fabric"}'::jsonb, true),
('furniture-living', 2, 'Marble coffee table', 'طاولة رخام للقهوة', '120 cm, white top, gold legs.', '120 سم، سطح أبيض، أرجل ذهبية.', 60.000, 'used', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{"material": "marble"}'::jsonb, true),
('furniture-living', 3, 'TV unit 180 cm', 'مكتبة تلفزيون 180', 'White MDF, cable holes, one shelf scuffed.', 'MDF أبيض، فتحات كيابل.', 45.000, 'used', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{"material": "MDF"}'::jsonb, true),
('furniture-living', 4, 'Accent armchair', 'كرسي مميز', 'Velvet green, one chair.', 'مخمل أخضر، كرسي واحد.', 35.000, 'like_new', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{"material": "velvet"}'::jsonb, true),
('furniture-living', 5, 'Side table pair', 'طاولتان جانبيتان', 'Oak finish, round, 45 cm.', 'لون سنديان، دائريتان.', 20.000, 'used', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{"material": "wood"}'::jsonb, true),
('furniture-living', 6, 'Floor lamp arc', 'لامبة أرضية قوس', 'Metal, bulb not included.', 'معدن، اللمبة غير مشمولة.', 25.000, 'used', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{"material": "metal"}'::jsonb, true),
('furniture-living', 7, 'Rug 200 by 300', 'سجادة 200 في 300', 'Wool blend, cream, professionally cleaned.', 'خليط صوف، كريمي، غسيل متخصص.', 40.000, 'used', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{"material": "wool"}'::jsonb, true),
('furniture-living', 8, 'Display cabinet', 'خزانة عرض', 'Glass doors, wood frame, three shelves.', 'أبواب زجاج، إطار خشب.', 70.000, 'used', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{"material": "wood"}'::jsonb, true),
('furniture-living', 9, 'L-shape sectional', 'كنب زاوية', 'Grey fabric, chaise on the right.', 'قماش رمادي، الشيز على اليمين.', 180.000, 'used', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{"material": "fabric"}'::jsonb, true),
('furniture-living', 10, 'Wall mirror 90 cm', 'مرآة جدار 90', 'Round, thin gold frame.', 'دائرية، إطار ذهبي رفيع.', 15.000, 'like_new', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{"material": "glass"}'::jsonb, true),
('furniture-bedroom', 1, 'Queen bed with storage', 'سرير كوين مع تخزين', 'White, hydraulic lift, mattress extra.', 'أبيض، رفع هيدروليك، المرتبة منفصلة.', 120.000, 'used', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{"material": "MDF"}'::jsonb, true),
('furniture-bedroom', 2, 'Six drawer dresser', 'تسريحة ستة أدراج', 'Oak, mirror not included.', 'سنديان، بدون مرآة.', 55.000, 'used', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{"material": "wood"}'::jsonb, true),
('furniture-bedroom', 3, 'Wardrobe 200 cm', 'خزانة 200 سم', 'Sliding doors, white, hanging rail.', 'أبواب سحاب، أبيض، علاق.', 150.000, 'used', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{"material": "MDF"}'::jsonb, true),
('furniture-bedroom', 4, 'Pair of bedside tables', 'كومودينو زوج', 'One drawer each, grey.', 'درج لكل واحد، رمادي.', 30.000, 'used', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{"material": "MDF"}'::jsonb, true),
('furniture-bedroom', 5, 'King mattress medium', 'مرتبة كينج متوسطة', 'About two years, cover washed, no stains.', 'نحو سنتين، الغطاء مغسول.', 70.000, 'used', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{"material": "foam"}'::jsonb, true),
('furniture-bedroom', 6, 'Vanity desk with mirror', 'تسريحة مع مرآة', 'White, one stool, lights work.', 'أبيض، كرسي، الإضاءة تعمل.', 40.000, 'used', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{"material": "MDF"}'::jsonb, true),
('furniture-bedroom', 7, 'Single bed for a child', 'سرير مفرد لطفل', 'Pine, 90 by 190, slats included.', 'صنوبر، 90 في 190.', 45.000, 'used', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{"material": "wood"}'::jsonb, true),
('furniture-bedroom', 8, 'Blackout curtains pair', 'ستائر عازلة زوج', 'Width for a 150 cm window, grey.', 'لعرض نافذة 150، رمادي.', 18.000, 'used', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{"material": "fabric"}'::jsonb, true),
('furniture-bedroom', 9, 'Blanket storage bench', 'صندوق تخزين عند السرير', 'Upholstered lid, beige.', 'غطاء منجد، بيج.', 25.000, 'used', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{"material": "fabric"}'::jsonb, true),
('furniture-bedroom', 10, 'Reading wall lamp', 'إضاءة قراءة جدارية', 'Brass colour, swing arm.', 'لون نحاس، ذراع متحرك.', 8.000, 'like_new', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{"material": "metal"}'::jsonb, true),
('furniture-dining', 1, 'Six seat dining table', 'سفرة ستة أشخاص', 'Wood top, 160 cm, chairs included.', 'سطح خشب، 160 سم، مع الكراسي.', 140.000, 'used', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{"material": "wood"}'::jsonb, true),
('furniture-dining', 2, 'Marble dining table', 'سفرة رخام', 'Four chairs, 140 cm, white top.', 'أربعة كراسي، 140 سم.', 220.000, 'used', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{"material": "marble"}'::jsonb, true),
('furniture-dining', 3, 'Buffet sideboard', 'بوفيه جانبي', '160 cm, oak, two cabinets.', '160 سم، سنديان، خزانتاان.', 80.000, 'used', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{"material": "wood"}'::jsonb, true),
('furniture-dining', 4, 'Glass dining table', 'سفرة زجاج', 'Round 110 cm, four metal chairs.', 'دائرية 110، أربعة كراسي معدن.', 60.000, 'used', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{"material": "glass"}'::jsonb, true),
('furniture-dining', 5, 'Bar stools pair', 'كرسيا بار', 'Counter height, black, footrest.', 'ارتفاع كاونتر، أسود.', 30.000, 'used', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{"material": "metal"}'::jsonb, true),
('furniture-dining', 6, 'Extendable table', 'سفرة قابلة للتمديد', 'Seats six to eight, oak, leaves stored inside.', 'من ستة إلى ثمانية، سنديان.', 160.000, 'used', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{"material": "wood"}'::jsonb, true),
('furniture-dining', 7, 'Upholstered dining chairs', 'كراسي سفرة منجدة', 'Set of four, beige fabric.', 'طقم أربعة، قماش بيج.', 50.000, 'used', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{"material": "fabric"}'::jsonb, true),
('furniture-dining', 8, 'Serving cart', 'عربة تقديم', 'Two tiers, wood and metal.', 'دوران، خشب ومعدن.', 25.000, 'used', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{"material": "wood"}'::jsonb, true),
('furniture-dining', 9, 'Kids table and two chairs', 'طاولة أطفال وكرسيان', 'White, plastic, for ages about 3 to 7.', 'أبيض، بلاستيك.', 20.000, 'used', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{"material": "plastic"}'::jsonb, true),
('furniture-dining', 10, 'Pendant light for a table', 'تعليقة إنارة للسفرة', 'Three glass shades, bulbs extra.', 'ثلاث زجاجات، اللمبات منفصلة.', 18.000, 'like_new', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{"material": "glass"}'::jsonb, true),
('furniture-office', 1, 'Executive desk 160 cm', 'مكتب إداري 160', 'Walnut finish, cable tray, no chair.', 'لون جوز، مجرى كيابل.', 90.000, 'used', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{"material": "wood"}'::jsonb, true),
('furniture-office', 2, 'Ergonomic office chair', 'كرسي مكتب مريح', 'Mesh back, lumbar, gas lift works.', 'ظهر شبك، دعم أسفل الظهر.', 55.000, 'used', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{"material": "mesh"}'::jsonb, true),
('furniture-office', 3, 'Two drawer filing cabinet', 'خزانة ملفات درجين', 'Lock and key, grey metal.', 'قفل ومفتاح، معدن رمادي.', 20.000, 'used', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{"material": "metal"}'::jsonb, true),
('furniture-office', 4, 'Bookshelf 180 cm', 'مكتبة 180 سم', 'Five shelves, white, one back panel taped.', 'خمسة أرفف، أبيض.', 40.000, 'used', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{"material": "MDF"}'::jsonb, true),
('furniture-office', 5, 'Meeting table 200 cm', 'طاولة اجتماع 200', 'Seats eight, wood top, no chairs.', 'لثمانية، سطح خشب.', 150.000, 'used', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{"material": "wood"}'::jsonb, true),
('furniture-office', 6, 'Monitor arm', 'حامل شاشة', 'Single arm, clamp, up to 32 inch.', 'ذراع واحدة، حتى 32 إنش.', 12.000, 'like_new', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{"material": "metal"}'::jsonb, true),
('furniture-office', 7, 'Visitor chairs pair', 'كرسيا زوار', 'Black fabric, stackable.', 'قماش أسود، تتراص.', 30.000, 'used', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{"material": "fabric"}'::jsonb, true),
('furniture-office', 8, 'Standing desk converter', 'محول مكتب واقف', 'Sits on a desk, keyboard tray.', 'يوضع فوق المكتب، درج كيبورد.', 35.000, 'used', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{"material": "metal"}'::jsonb, true),
('furniture-office', 9, 'Whiteboard 120 by 90', 'سبورة 120 في 90', 'Magnetic, wall fixings included.', 'مغناطيس، مع التثبيت.', 15.000, 'used', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{"material": "metal"}'::jsonb, true),
('furniture-office', 10, 'Desk lamp LED', 'مصباح مكتب LED', 'Dimmable, USB port.', 'شدة قابلة للضبط، منفذ USB.', 6.000, 'new', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{"material": "plastic"}'::jsonb, true),
('furniture-outdoor', 1, 'Plastic garden set', 'طقم حديقة بلاستيك', 'Table and four chairs, white, for a yard.', 'طاولة وأربعة كراسي، أبيض.', 45.000, 'used', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{"material": "plastic"}'::jsonb, true),
('furniture-outdoor', 2, 'Teak bench', 'دنكة تيك', '120 cm, oil finished, no cushions.', '120 سم، مدهون زيت.', 70.000, 'used', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{"material": "wood"}'::jsonb, true),
('furniture-outdoor', 3, 'Sun lounger pair', 'كرسيا استلقاء', 'Aluminium, adjustable back.', 'ألمنيوم، ظهر قابل للضبط.', 40.000, 'used', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{"material": "metal"}'::jsonb, true),
('furniture-outdoor', 4, 'Outdoor sofa three seat', 'كنبة خارجية ثلاثية', 'Synthetic rattan, beige cushions.', 'راتان صناعي، وسائد بيج.', 110.000, 'used', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{"material": "rattan"}'::jsonb, true),
('furniture-outdoor', 5, 'Folding bistro set', 'طقم بيسترو يطوى', 'Two chairs and a small table, balcony size.', 'كرسيان وطاولة صغيرة للبلكونة.', 25.000, 'used', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{"material": "metal"}'::jsonb, true),
('furniture-outdoor', 6, 'Shade sail 3 by 3', 'شراع تظليل 3 في 3', 'Sand colour, fixings included.', 'لون رملي، مع التثبيت.', 20.000, 'like_new', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{"material": "fabric"}'::jsonb, true),
('furniture-outdoor', 7, 'Planter boxes pair', 'صندوقا زراعة', 'Wood, 60 cm, liner included.', 'خشب، 60 سم، مع العازل.', 18.000, 'used', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{"material": "wood"}'::jsonb, true),
('furniture-outdoor', 8, 'Hammock chair', 'كرسي أرجوحة', 'With a stand, cotton rope.', 'مع الحامل، حبل قطن.', 22.000, 'used', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{"material": "rope"}'::jsonb, true),
('furniture-outdoor', 9, 'Side table concrete', 'طاولة جانبية خرسانية', 'Round, 40 cm, for outdoors.', 'دائرية، 40 سم.', 15.000, 'used', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{"material": "concrete"}'::jsonb, true),
('furniture-outdoor', 10, 'Outdoor rug 160 by 230', 'سجادة خارجية 160 في 230', 'Flatweave, sand and blue.', 'نسيج مسطح، رملي وأزرق.', 28.000, 'used', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{"material": "polypropylene"}'::jsonb, true),
('jobs-full-time', 1, 'Accountant full time', 'محاسب دوام كامل', 'Sunday to Thursday office role, two years of experience preferred. Monthly salary shown.', 'من الأحد إلى الخميس. الراتب الشهري ظاهر في السعر.', 450.000, 'not_applicable', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, false),
('jobs-full-time', 2, 'Retail supervisor', 'مشرف مبيعات', 'Mall shop, six days, Arabic and English with customers.', 'محل في مجمع، ستة أيام، عربي وإنجليزي مع الزبائن.', 380.000, 'not_applicable', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, false),
('jobs-full-time', 3, 'Site civil engineer', 'مهندس مدني موقع', 'Residential projects, site visits across Kuwait. Monthly salary shown.', 'مشاريع سكنية، زيارات مواقع. الراتب شهري.', 700.000, 'not_applicable', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, false),
('jobs-full-time', 4, 'Receptionist', 'موظف استقبال', 'Clinic front desk, Sunday to Thursday, 8 to 4.', 'استقبال عيادة، من 8 إلى 4.', 280.000, 'not_applicable', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, false),
('jobs-full-time', 5, 'Heavy truck driver', 'سائق شاحنة', 'Valid heavy licence, local deliveries, monthly salary shown.', 'رخصة ثقيل سارية، توصيل داخلي.', 320.000, 'not_applicable', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, false),
('jobs-full-time', 6, 'Graphic designer', 'مصمم جرافيك', 'In-house brand work, Sunday to Thursday.', 'عمل هوية داخلي، من الأحد إلى الخميس.', 400.000, 'not_applicable', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, false),
('jobs-full-time', 7, 'Nursery teacher', 'معلمة حضانة', 'Ages 3 to 5, Arabic and English songs and play.', 'أعمار 3 إلى 5، لعب وأناشيد.', 300.000, 'not_applicable', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, false),
('jobs-full-time', 8, 'Warehouse storekeeper', 'أمين مستودع', 'Stock counts, forklift licence is an advantage.', 'جرد، رخصة رافعة ميزة.', 260.000, 'not_applicable', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, false),
('jobs-full-time', 9, 'Chef for a small kitchen', 'طباخ لمطبخ صغير', 'Arabic and grill menu, six days. Monthly salary shown.', 'قائمة عربية ومشاوي. الراتب شهري.', 350.000, 'not_applicable', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, false),
('jobs-full-time', 10, 'Customer support officer', 'موظف دعم عملاء', 'Phone and chat, Arabic required, English useful.', 'هاتف ومحادثة، العربية مطلوبة.', 330.000, 'not_applicable', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, false),
('jobs-part-time', 1, 'Evening shop cashier', 'كاشير محل مسائي', '4 pm to 10 pm, four days. Monthly amount shown.', 'من 4 إلى 10، أربعة أيام. المبلغ شهري.', 180.000, 'not_applicable', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, false),
('jobs-part-time', 2, 'Weekend tutor assistant', 'مساعد مدرس نهاية الأسبوع', 'Saturday classes, maths for intermediate students.', 'حصص السبت، رياضيات للمتوسط.', 120.000, 'not_applicable', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, false),
('jobs-part-time', 3, 'Cafe barista mornings', 'باريستا صباحي', 'Three mornings a week, training given.', 'ثلاثة صباحات، مع تدريب.', 160.000, 'not_applicable', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, false),
('jobs-part-time', 4, 'Delivery rider evenings', 'موصل طلبات مساءً', 'Own motorcycle, Kuwait areas, fuel discussed.', 'دراجة خاصة، المناطق داخل الكويت.', 200.000, 'not_applicable', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, false),
('jobs-part-time', 5, 'Clinic receptionist afternoons', 'استقبال عيادة بعد الظهر', 'Sunday, Tuesday, Thursday.', 'الأحد والثلاثاء والخميس.', 150.000, 'not_applicable', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, false),
('jobs-part-time', 6, 'Event usher', 'منظم مناسبات', 'Per event, about five hours, smart clothes.', 'لكل مناسبة، نحو خمس ساعات.', 8.000, 'not_applicable', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, false),
('jobs-part-time', 7, 'Gym floor assistant', 'مساعد صالة رياضة', 'Evenings, cleaning equipment and welcoming members.', 'مساءً، تنظيف الأجهزة واستقبال.', 140.000, 'not_applicable', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, false),
('jobs-part-time', 8, 'Arabic calligrapher stalls', 'خطاط لأركان', 'Per event, names and short phrases.', 'لكل ركن، أسماء وعبارات قصيرة.', 15.000, 'not_applicable', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, false),
('jobs-part-time', 9, 'Warehouse picker weekends', 'تجهيز طلبات نهاية الأسبوع', 'Friday and Saturday, standing work.', 'الجمعة والسبت، عمل وقوف.', 130.000, 'not_applicable', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, false),
('jobs-part-time', 10, 'Kids party helper', 'مساعدة حفلات أطفال', 'Per party, two to three hours.', 'لكل حفلة، ساعتان إلى ثلاث.', 10.000, 'not_applicable', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, false),
('jobs-freelance', 1, 'Freelance social media', 'إدارة حسابات حرة', 'Per month for one small shop, three posts a week.', 'شهرياً لمحل صغير، ثلاث منشورات.', 150.000, 'not_applicable', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, false),
('jobs-freelance', 2, 'Wedding film editor', 'مونتير أفراح', 'Per film, highlights of about three minutes.', 'لكل فيلم، ملخص نحو ثلاث دقائق.', 80.000, 'not_applicable', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, false),
('jobs-freelance', 3, 'Logo design', 'تصميم شعار', 'Two concepts and one revision.', 'فكرتان وتعديل واحد.', 40.000, 'not_applicable', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, false),
('jobs-freelance', 4, 'Arabic translator', 'مترجم عربي', 'Per page, general documents, not legal stamps.', 'للصفحة، مستندات عامة.', 10.000, 'not_applicable', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, false),
('jobs-freelance', 5, 'Home cook for a diwaniya', 'طباخ منزلي لديوانية', 'One dinner for about twenty, menu agreed first.', 'عشاء لنحو عشرين، القائمة تتفق أولاً.', 60.000, 'not_applicable', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, false),
('jobs-freelance', 6, 'Photographer half day', 'مصور نصف يوم', 'Up to four hours, edited set.', 'حتى أربع ساعات، صور معدلة.', 70.000, 'not_applicable', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, false),
('jobs-freelance', 7, 'Excel bookkeeping', 'تنظيم دفاتر إكسل', 'One month of a small shop''s sales sheet.', 'شهر لمبيعات محل صغير.', 50.000, 'not_applicable', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, false),
('jobs-freelance', 8, 'Voice over Arabic', 'تعليق صوتي عربي', 'Up to two minutes, one revision.', 'حتى دقيقتين، تعديل واحد.', 25.000, 'not_applicable', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, false),
('jobs-freelance', 9, 'Furniture assembly visits', 'زيارات تركيب أثاث', 'Per visit, one or two flat-pack items.', 'للزيارة، قطعة أو قطعتان.', 15.000, 'not_applicable', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, false),
('jobs-freelance', 10, 'Private driver by the hour', 'سائق خاص بالساعة', 'Own car or the client''s, inside Kuwait.', 'سيارته أو سيارة العميل، داخل الكويت.', 5.000, 'not_applicable', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, false),
('jobs-remote', 1, 'Remote customer chat', 'دعم محادثة عن بعد', 'Arabic shifts from home, monthly salary shown.', 'ورديات عربية من البيت. الراتب شهري.', 300.000, 'not_applicable', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, false),
('jobs-remote', 2, 'Bilingual content writer', 'كاتب محتوى ثنائي اللغة', 'Eight articles a month, Arabic and English.', 'ثماني مقالات شهرياً.', 250.000, 'not_applicable', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, false),
('jobs-remote', 3, 'Data entry from home', 'إدخال بيانات من البيت', 'Spreadsheets, Sunday to Thursday mornings.', 'جداول، صباح الأحد إلى الخميس.', 180.000, 'not_applicable', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, false),
('jobs-remote', 4, 'Online maths tutor', 'مدرس رياضيات أونلاين', 'Per hour, secondary school, Zoom.', 'للساعة، ثانوي.', 8.000, 'not_applicable', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, false),
('jobs-remote', 5, 'Remote bookkeeper', 'محاسب عن بعد', 'Monthly close for a small trading company.', 'إقفال شهري لشركة تجارية صغيرة.', 350.000, 'not_applicable', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, false),
('jobs-remote', 6, 'UI designer contract', 'مصمم واجهات بعقد', 'One product screen set per month.', 'مجموعة شاشات شهرياً.', 400.000, 'not_applicable', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, false),
('jobs-remote', 7, 'Arabic proofreader', 'مدقق لغوي عربي', 'About twenty pages a week from home.', 'نحو عشرين صفحة أسبوعياً.', 200.000, 'not_applicable', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, false),
('jobs-remote', 8, 'Social ads operator', 'مشغل إعلانات', 'One ad account, weekly report.', 'حساب إعلانات واحد وتقرير أسبوعي.', 280.000, 'not_applicable', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, false),
('jobs-remote', 9, 'Transcription Arabic', 'تفريغ صوتي عربي', 'Per audio hour, clear speech.', 'لكل ساعة صوت واضحة.', 6.000, 'not_applicable', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, false),
('jobs-remote', 10, 'Virtual assistant', 'مساعد افتراضي', 'Email and calendar, twenty hours a week.', 'بريد وجدول، عشرون ساعة أسبوعياً.', 220.000, 'not_applicable', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, false),
('education-tutoring', 1, 'Maths tutoring grade 10', 'رياضيات صف عاشر', 'Per hour at the student''s home in Kuwait.', 'للساعة في بيت الطالب داخل الكويت.', 8.000, 'not_applicable', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, false),
('education-tutoring', 2, 'English conversation', 'محادثة إنجليزية', 'Per hour, adults, focus on speaking.', 'للساعة، كبار، تركيز على الحديث.', 6.000, 'not_applicable', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, false),
('education-tutoring', 3, 'Arabic for non-native children', 'عربي لأطفال غير ناطقين', 'Per hour, reading and writing basics.', 'للساعة، قراءة وكتابة أساسية.', 7.000, 'not_applicable', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, false),
('education-tutoring', 4, 'Physics grade 12', 'فيزياء صف ثاني عشر', 'Per hour, school curriculum, problem practice.', 'للساعة، منهج المدرسة وحل مسائل.', 10.000, 'not_applicable', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, false),
('education-tutoring', 5, 'Quran reading for children', 'تلاوة قرآن للأطفال', 'Per hour, tajweed basics, at home.', 'للساعة، تجويد مبسط، في البيت.', 5.000, 'not_applicable', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, false),
('education-tutoring', 6, 'French beginner', 'فرنسي للمبتدئين', 'Per hour, adults, alphabet to simple dialogue.', 'للساعة، كبار، من الحروف إلى حوار بسيط.', 8.000, 'not_applicable', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, false),
('education-tutoring', 7, 'Primary science', 'علوم ابتدائي', 'Per hour, grades 4 to 6.', 'للساعة، صفوف 4 إلى 6.', 6.000, 'not_applicable', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, false),
('education-tutoring', 8, 'IELTS writing', 'كتابة آيلتس', 'Per hour, task 1 and task 2 feedback.', 'للساعة، مراجعة المهمتين.', 12.000, 'not_applicable', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, false),
('education-tutoring', 9, 'Accounting basics', 'مبادئ محاسبة', 'Per hour, college introductory course.', 'للساعة، مقرر جامعي تمهيدي.', 9.000, 'not_applicable', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, false),
('education-tutoring', 10, 'Piano for beginners', 'بيانو للمبتدئين', 'Per hour, keyboard required at the home.', 'للساعة، يلزم أورغ في البيت.', 10.000, 'not_applicable', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, false),
('education-courses', 1, 'Excel for office staff', 'إكسل لموظفي المكاتب', 'Four evenings, formulas and pivot tables.', 'أربع أمسيات، معادلات وجداول محورية.', 40.000, 'not_applicable', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, false),
('education-courses', 2, 'Beginner photography', 'تصوير للمبتدئين', 'Three sessions, bring any camera or phone.', 'ثلاث جلسات، أي كاميرا أو جوال.', 60.000, 'not_applicable', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, false),
('education-courses', 3, 'Arabic calligraphy course', 'دورة خط عربي', 'Ruqaa basics, six hours, tools list sent first.', 'رقعة، ست ساعات.', 45.000, 'not_applicable', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, false),
('education-courses', 4, 'Home baking weekend', 'خبز منزلي في عطلة', 'One Saturday, bread and a simple cake.', 'سبت واحد، خبز وكيك بسيط.', 35.000, 'not_applicable', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, false),
('education-courses', 5, 'Spoken English intensive', 'إنجليزي مكثف للمحادثة', 'Ten hours over two weeks, small group.', 'عشر ساعات في أسبوعين، مجموعة صغيرة.', 80.000, 'not_applicable', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, false),
('education-courses', 6, 'Intro to Python', 'مقدمة بايثون', 'Five sessions, laptop required.', 'خمس جلسات، يلزم لابتوب.', 90.000, 'not_applicable', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, false),
('education-courses', 7, 'First aid awareness', 'توعية إسعاف أولي', 'One day, adult learners, certificate of attendance only.', 'يوم واحد، شهادة حضور فقط.', 30.000, 'not_applicable', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, false),
('education-courses', 8, 'Social media for shops', 'سوشال ميديا للمحلات', 'Two evenings, posting and simple ads.', 'أمسيتان، نشر وإعلانات بسيطة.', 50.000, 'not_applicable', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, false),
('education-courses', 9, 'Kids robotics club', 'نادي روبوت للأطفال', 'Four Saturdays, ages 9 to 12, kit used in class.', 'أربعة سبتات، أعمار 9 إلى 12.', 70.000, 'not_applicable', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, false),
('education-courses', 10, 'Watercolour afternoon', 'ألوان مائية بعد الظهر', 'One session, paper included, brushes extra.', 'جلسة واحدة، الورق مشمول.', 25.000, 'not_applicable', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, false),
('education-books', 1, 'Grade 11 maths textbook', 'كتاب رياضيات صف 11', 'School edition, light highlighting.', 'طبعة مدرسية، تظليل خفيف.', 3.000, 'used', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, true),
('education-books', 2, 'Arabic stories for children', 'قصص عربية للأطفال', 'Set of five picture books.', 'خمس قصص مصورة.', 2.000, 'like_new', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, true),
('education-books', 3, 'IELTS practice book', 'كتاب تدريب آيلتس', 'Cambridge style practice, answers written in pencil.', 'تدريبات، إجابات بقلم رصاص.', 4.000, 'used', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('education-books', 4, 'University physics volume', 'مجلد فيزياء جامعي', 'Introductory mechanics, cover intact.', 'ميكانيكا تمهيدية.', 8.000, 'used', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('education-books', 5, 'Cookbook Kuwaiti dishes', 'كتاب أكلات كويتية', 'Home recipes, colour photos.', 'وصفات بيتية، صور ملونة.', 5.000, 'like_new', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, true),
('education-books', 6, 'English graded readers', 'قصص إنجليزية متدرجة', 'Pack of eight, intermediate level.', 'ثماني قصص، مستوى متوسط.', 3.000, 'used', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, true),
('education-books', 7, 'Quran with colour tajweed', 'مصحف تجويد ملون', 'Medium size, hardcover.', 'مقاس متوسط، غلاف صلب.', 4.000, 'like_new', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, true),
('education-books', 8, 'Accounting principles', 'مبادئ المحاسبة', 'University text, some notes in the margins.', 'كتاب جامعي، ملاحظات على الهامش.', 6.000, 'used', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, true),
('education-books', 9, 'Atlas for school', 'أطلس مدرسي', 'Arabic labels, maps complete.', 'عناوين عربية، الخرائط كاملة.', 2.000, 'used', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('education-books', 10, 'Dictionary Arabic English', 'قاموس عربي إنجليزي', 'Pocket size, cover worn, pages complete.', 'مقاس جيب، الغلاف مستعمل.', 3.000, 'used', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('education-supplies', 1, 'A4 copy paper box', 'كرتون ورق A4', 'Five reams, 80 gsm.', 'خمس رزم، 80 غرام.', 4.000, 'new', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, true),
('education-supplies', 2, 'Geometry set', 'طقم هندسة', 'Compass, ruler, protractor, in a tin.', 'فرجار ومسطرة ومنقلة.', 1.500, 'new', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, true),
('education-supplies', 3, 'Coloured pencils 24', 'أقلام ملونة 24', 'For school, sharpened.', 'للمدرسة، مبرية.', 2.000, 'new', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('education-supplies', 4, 'Scientific calculator', 'آلة حاسبة علمية', 'School approved style, battery new.', 'مناسبة للمدرسة، بطارية جديدة.', 6.000, 'used', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('education-supplies', 5, 'Whiteboard markers pack', 'أقلام سبورة', 'Eight colours, dry erase.', 'ثمانية ألوان.', 1.000, 'new', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, true),
('education-supplies', 6, 'Binder and dividers', 'ملف وفواصل', 'A4 ring binder, five dividers.', 'ملف حلقات وخمسة فواصل.', 1.500, 'new', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, true),
('education-supplies', 7, 'School backpack navy', 'شنطة مدرسية كحلي', 'Padded laptop sleeve, for intermediate students.', 'جيب لابتوب مبطن.', 5.000, 'new', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, true),
('education-supplies', 8, 'Art sketch pad', 'كراسة رسم', 'A3, 20 sheets, 160 gsm.', 'A3، 20 ورقة.', 1.000, 'new', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, true),
('education-supplies', 9, 'Sticky notes tower', 'برج ملاحظات لاصقة', 'Twelve pads, mixed colours.', 'اثنتا عشرة نوتة.', 0.750, 'new', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('education-supplies', 10, 'Pencil case filled', 'مقلمة معبأة', 'Pens, pencils, eraser, sharpener.', 'أقلام وممحاة وبراية.', 2.500, 'new', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('miscellaneous-collectibles', 1, 'Kuwait postage set 1960s', 'طوابع كويت الستينات', 'Twelve used stamps in a stock card, not graded.', 'اثنا عشر طابعاً مستعملاً، غير مصنفة.', 25.000, 'used', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, true),
('miscellaneous-collectibles', 2, 'Old pearl diving photo', 'صورة غوص قديمة', 'Reprint of a harbour scene, framed.', 'إعادة طباعة لمشهد الميناء، مؤطرة.', 15.000, 'used', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, true),
('miscellaneous-collectibles', 3, 'Silver coin one dinar', 'عملة فضية دينار', 'Commemorative, capsule, circulation wear.', 'تذكارية، في كبسولة.', 40.000, 'used', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('miscellaneous-collectibles', 4, 'Vintage radio transistor', 'راديو ترانزيستور قديم', 'Works on batteries, dial lights.', 'يعمل بالبطاريات.', 20.000, 'used', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('miscellaneous-collectibles', 5, 'Football scarf 1990s', 'وشاح كرة من التسعينات', 'Local club colours, no modern tags.', 'ألوان ناد محلي.', 8.000, 'used', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, true),
('miscellaneous-collectibles', 6, 'Brass dallah', 'دلة نحاس', 'Traditional coffee pot, polished, 25 cm.', 'دلة تقليدية، 25 سم.', 30.000, 'used', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, true),
('miscellaneous-collectibles', 7, 'Map of old Kuwait', 'خريطة الكويت القديمة', 'Paper print, 1970s roads, framed.', 'طباعة ورق، طرق السبعينات.', 12.000, 'used', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, true),
('miscellaneous-collectibles', 8, 'Film camera point and shoot', 'كاميرا فيلم صغيرة', '35 mm, untested with a roll, cosmetically good.', '35 ملم، لم تجرب بفيلم.', 18.000, 'used', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, true),
('miscellaneous-collectibles', 9, 'Enamel tray floral', 'صينية مينا مزهرة', 'Round, 30 cm, small chip on the rim.', 'دائرية 30 سم، شظية صغيرة على الحافة.', 10.000, 'used', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('miscellaneous-collectibles', 10, 'Matchbox car set', 'طقم سيارات صغيرة', 'Eight die-cast cars from the 1980s, played with.', 'ثماني سيارات من الثمانينات.', 14.000, 'used', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('miscellaneous-tools', 1, 'Cordless drill 18V', 'دريل لاسلكي 18 فولت', 'Two batteries, charger, chuck works.', 'بطاريتان وشاحن.', 25.000, 'used', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, true),
('miscellaneous-tools', 2, 'Socket set 40 piece', 'طقم بكس 40 قطعة', 'Metric, case cracked but complete.', 'متري، العلبة مشققة والطقم كامل.', 15.000, 'used', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, true),
('miscellaneous-tools', 3, 'Circular saw', 'منشار دائري', 'Corded, 7 inch, blade is new.', 'بسلك، 7 إنش، شفرة جديدة.', 30.000, 'used', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('miscellaneous-tools', 4, 'Ladder aluminium 6 step', 'سلم ألمنيوم 6 درجات', 'Folds, locks hold.', 'يطوى، الأقفال تمسك.', 18.000, 'used', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('miscellaneous-tools', 5, 'Measuring laser', 'مقياس ليزر', '20 metre range, battery included.', 'مدى 20 متر.', 12.000, 'used', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, true),
('miscellaneous-tools', 6, 'Angle grinder', 'صاروخ جلخ', '4.5 inch, guard included, disc extra.', '4.5 إنش، مع الواقي.', 16.000, 'used', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, true),
('miscellaneous-tools', 7, 'Tool box steel', 'صندوق عدة حديد', 'Three trays, some hand tools inside.', 'ثلاث صواني، مع عدة يدوية.', 10.000, 'used', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, true),
('miscellaneous-tools', 8, 'Pipe wrench 18 inch', 'مفتاح مواسير 18', 'Steel, jaws align.', 'حديد، الفكان ينطبقان.', 8.000, 'used', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, true),
('miscellaneous-tools', 9, 'Heat gun', 'مسطرة هواء ساخن', 'Two speeds, for paint and shrink.', 'سرعتان.', 9.000, 'used', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('miscellaneous-tools', 10, 'Work gloves and glasses', 'قفازات ونظارة عمل', 'Three pairs of gloves and one clear glasses.', 'ثلاثة قفازات ونظارة.', 4.000, 'new', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('miscellaneous-free', 1, 'Moving boxes giveaway', 'كراتين نقل مجاناً', 'About fifteen flattened boxes, pickup this week.', 'نحو خمس عشرة كرتونة، استلام هذا الأسبوع.', 0.000, 'used', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, false),
('miscellaneous-free', 2, 'Children books free', 'كتب أطفال مجاناً', 'Arabic picture books, ages about 4 to 8.', 'قصص مصورة، أعمار نحو 4 إلى 8.', 0.000, 'used', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, false),
('miscellaneous-free', 3, 'Plastic chairs free', 'كراسي بلاستيك مجاناً', 'Four white chairs, one leg scuffed.', 'أربعة بيضاء، رجل فيها خدش.', 0.000, 'used', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, false),
('miscellaneous-free', 4, 'Curtain rods free', 'قضبان ستائر مجاناً', 'Two extendable rods, finials included.', 'قضيبان قابلان للتمديد.', 0.000, 'used', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, false),
('miscellaneous-free', 5, 'Flower pots free', 'أحواض زرع مجاناً', 'Six ceramic pots, plants not included.', 'ستة أحواض، بدون نباتات.', 0.000, 'used', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, false),
('miscellaneous-free', 6, 'DVD films free', 'أفلام دي في دي مجاناً', 'A small box of family films, discs only.', 'علبة صغيرة، الأقراص فقط.', 0.000, 'used', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, false),
('miscellaneous-free', 7, 'Office binders free', 'ملفات مكتب مجاناً', 'Ten empty ring binders.', 'عشرة ملفات فارغة.', 0.000, 'used', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, false),
('miscellaneous-free', 8, 'Baby clothes bundle', 'ملابس رضيع مجاناً', 'Washed, 0 to 6 months, about twenty pieces.', 'مغسولة، 0 إلى 6 أشهر.', 0.000, 'used', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, false),
('miscellaneous-free', 9, 'Magazines stack free', 'مجلات مجاناً', 'Design magazines, last three years.', 'مجلات تصميم، ثلاث سنوات.', 0.000, 'used', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, false),
('miscellaneous-free', 10, 'Wooden pallet free', 'طبلي خشب مجاناً', 'One clean pallet, pickup from a yard.', 'طبلي واحد نظيف، استلام من الحوش.', 0.000, 'used', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, false),
('miscellaneous-other', 1, 'Pressure washer', 'مضخة غسيل ضغط', 'Electric, hose and gun, for a yard.', 'كهرباء، لاي ومسدس.', 35.000, 'used', 'capital', 'Sharq', 'شرق', 'Capital', 'العاصمة', '{}'::jsonb, true),
('miscellaneous-other', 2, 'Sewing machine domestic', 'ماكينة خياطة منزلية', 'Straight and zigzag, pedal included.', 'غرزة مستقيمة وزجزاج.', 40.000, 'used', 'hawalli', 'Salmiya', 'السالمية', 'Hawalli', 'حولي', '{}'::jsonb, true),
('miscellaneous-other', 3, 'Vacuum cleaner bagless', 'مكنسة بدون أكياس', '1600 watt, tools for sofa and floor.', '1600 واط، ملحقات كنب وأرض.', 22.000, 'used', 'farwaniya', 'Khaitan', 'خيطان', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('miscellaneous-other', 4, 'Iron and board', 'مكواة وطاولة كوي', 'Steam iron works, board cover faded.', 'المكواة تعمل، غطاء الطاولة باهت.', 8.000, 'used', 'ahmadi', 'Fahaheel', 'الفحيحيل', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true),
('miscellaneous-other', 5, 'Dehumidifier small', 'مزيل رطوبة صغير', 'For one room, tank 2 litres.', 'لغرفة، خزان 2 لتر.', 28.000, 'used', 'jahra', 'Jahra', 'الجهراء', 'Jahra', 'الجهراء', '{}'::jsonb, true),
('miscellaneous-other', 6, 'Safe box digital', 'خزنة رقمية صغيرة', 'For documents, reset instructions included.', 'للأوراق، مع طريقة التصفير.', 30.000, 'used', 'mubarak-al-kabeer', 'Sabah Al Salem', 'صباح السالم', 'Mubarak Al-Kabeer', 'مبارك الكبير', '{}'::jsonb, true),
('miscellaneous-other', 7, 'Luggage set three', 'طقم حقائب ثلاث', 'Hard shell, one wheel replaced.', 'قشرة صلبة، عجلة مبدلة.', 25.000, 'used', 'capital', 'Bneid Al Gar', 'بنيد القار', 'Capital', 'العاصمة', '{}'::jsonb, true),
('miscellaneous-other', 8, 'Blender 1.5 litre', 'خلاط 1.5 لتر', 'Two speeds, jar has no cracks.', 'سرعتان، الكوب سليم.', 10.000, 'used', 'hawalli', 'Bayan', 'بيان', 'Hawalli', 'حولي', '{}'::jsonb, true),
('miscellaneous-other', 9, 'Air purifier', 'منقي هواء', 'For a bedroom, filter has a few months left.', 'لغرفة نوم، الفلتر فيه أشهر.', 32.000, 'used', 'farwaniya', 'Jleeb Al-Shuyoukh', 'جليب الشيوخ', 'Farwaniya', 'الفروانية', '{}'::jsonb, true),
('miscellaneous-other', 10, 'Extension lead 5 metre', 'توصيلة 5 متر', 'Four sockets, surge light, unused.', 'أربع فيش، لم تستخدم.', 4.000, 'new', 'ahmadi', 'Mangaf', 'المنقف', 'Ahmadi', 'الأحمدي', '{}'::jsonb, true)
;

insert into demo_catalog (
  slug, n, title_en, title_ar, spec_en, spec_ar, price, condition,
  city_slug, area_en, area_ar, gov_en, gov_ar, attributes, negotiable
)
select c.slug,
       n,
       c.name_en || ' sample ' || n,
       c.name_ar || ' نموذج ' || n,
       'Sample ' || c.name_en || ' listing for browsing ALSOOR. Not a real offer.',
       'إعلان تجريبي ضمن ' || c.name_ar || ' لتصفح السور. ليس عرضاً حقيقياً.',
       (10 + n)::numeric(12, 3),
       'not_applicable',
       (array['capital','hawalli','farwaniya','ahmadi','jahra','mubarak-al-kabeer'])[((n - 1) % 6) + 1],
       (array['Sharq','Salmiya','Khaitan','Fahaheel','Jahra','Sabah Al Salem'])[((n - 1) % 6) + 1],
       (array['شرق','السالمية','خيطان','الفحيحيل','الجهراء','صباح السالم'])[((n - 1) % 6) + 1],
       (array['Capital','Hawalli','Farwaniya','Ahmadi','Jahra','Mubarak Al-Kabeer'])[((n - 1) % 6) + 1],
       (array['العاصمة','حولي','الفروانية','الأحمدي','الجهراء','مبارك الكبير'])[((n - 1) % 6) + 1],
       '{}'::jsonb,
       true
from public.categories c
cross join generate_series(1, 10) as n
where c.is_active
  and not exists (select 1 from public.categories child where child.parent_id = c.id)
  and not exists (select 1 from demo_catalog d where d.slug = c.slug);


drop function if exists pg_temp.demo_listing_attributes(uuid, integer, jsonb);
create function pg_temp.demo_listing_attributes(p_category uuid, p_n integer, p_existing jsonb)
returns jsonb
language sql
stable
set search_path = ''
as $$
  select coalesce(p_existing, '{}'::jsonb) || coalesce((
    select jsonb_object_agg(a.key, chosen.value)
    from public.category_attributes a
    cross join lateral (
      select case a.data_type
        when 'text' then to_jsonb(left(a.label_en, 40))
        when 'integer' then to_jsonb((
          greatest(coalesce(a.min_value, 0), least(coalesce(a.max_value, 100), coalesce(a.min_value, 0) + p_n))
        )::integer)
        when 'number' then to_jsonb(
          greatest(coalesce(a.min_value, 1), least(coalesce(a.max_value, 1000), coalesce(a.min_value, 1) + p_n))
        )
        when 'boolean' then to_jsonb((p_n % 2) = 0)
        when 'select' then to_jsonb(a.options -> ((p_n - 1) % jsonb_array_length(a.options)) ->> 'value')
        when 'multi_select' then jsonb_build_array(a.options -> 0 ->> 'value')
        when 'date' then to_jsonb('2024-06-01'::text)
        else 'null'::jsonb
      end as value
    ) chosen
    where a.category_id = p_category
      and a.is_active
      and a.is_required
      and not (coalesce(p_existing, '{}'::jsonb) ? a.key)
  ), '{}'::jsonb)
$$;

insert into public.listings (
  owner_id, company_id, category_id, country_id, city_id,
  title, description, price_kwd, is_negotiable, condition, attributes,
  status, published_at, ranked_at, expires_at, created_at,
  contact_phone, contact_phone_published
)
select ctx.owner_id,
       ctx.company_id,
       cat.id,
       ctx.country_id,
       city.id,
       'DEMO | ' || row.title_en || ' | ' || row.title_ar,
       format(
         E'DEMO LISTING for ALSOOR. Sample data only. Not a real offer. The phone number is not monitored.\n\n%s. %s Located in %s, %s.\n\n%s. %s الموقع: %s، %s.\n\n[ALSOOR-DEMO:%s:%s]',
         row.title_en, row.spec_en, row.area_en, row.gov_en,
         row.title_ar, row.spec_ar, row.area_ar, row.gov_ar,
         cat.slug, lpad(row.n::text, 2, '0')
       ),
       row.price,
       row.negotiable,
       row.condition::public.listing_condition,
       pg_temp.demo_listing_attributes(cat.id, row.n, row.attributes),
       'active',
       now() - make_interval(mins => row.n),
       now() - make_interval(mins => row.n),
       now() + make_interval(days => ctx.duration_days),
       now() - interval '3 hours',
       '+96500000000',
       true
from demo_catalog row
join demo_ctx ctx on true
join public.categories cat on cat.slug = row.slug and cat.is_active
join public.cities city on city.country_id = ctx.country_id and city.slug = row.city_slug
where not exists (
  select 1 from public.listings existing
  where existing.owner_id = ctx.owner_id
    and existing.description like ('%[ALSOOR-DEMO:' || cat.slug || ':' || lpad(row.n::text, 2, '0') || ']%')
)
  and not exists (
    select 1 from public.categories child where child.parent_id = cat.id
  );

do $check$
declare
  v_owner uuid;
  v_bad integer;
  v_ready integer;
  v_leaves integer;
begin
  select owner_id into v_owner from demo_ctx;

  delete from private.event_outbox e
  where e.created_at >= transaction_timestamp()
    and e.aggregate_id in (
      select l.id from public.listings l
      where l.owner_id = v_owner
        and l.description like '%[ALSOOR-DEMO:%'
    );

  delete from public.notifications n
  where n.created_at >= transaction_timestamp()
    and (
      n.user_id = v_owner
      or (
        n.entity_type = 'listing'
        and n.entity_id in (
          select l.id from public.listings l
          where l.owner_id = v_owner
            and l.description like '%[ALSOOR-DEMO:%'
        )
      )
      or (
        n.entity_type = 'company'
        and n.entity_id in (
          select c.id from public.companies c
          where c.owner_id = v_owner and lower(c.slug) = 'alsoor-demo'
        )
      )
    );

  select count(*) into v_leaves
  from public.categories c
  where c.is_active
    and not exists (select 1 from public.categories child where child.parent_id = c.id);

  select count(*) into v_ready
  from public.categories c
  join lateral (
    select count(*) as n
    from public.listings l
    join demo_ctx ctx on l.owner_id = ctx.owner_id
    where l.category_id = c.id
      and l.status = 'active'
      and l.country_id = ctx.country_id
      and l.ranked_at is not null
      and l.expires_at > now()
      and l.description like ('%[ALSOOR-DEMO:' || c.slug || ':%')
  ) counts on true
  where c.is_active
    and not exists (select 1 from public.categories child where child.parent_id = c.id)
    and counts.n = 10;

  if v_ready is distinct from v_leaves then
    raise exception 'demo_seed_incomplete'
      using errcode = '23514',
            detail = format('%s of %s leaf categories have 10 active Kuwait demo listings.', v_ready, v_leaves);
  end if;

  select count(*) into v_bad
  from public.notifications n
  where n.created_at >= transaction_timestamp()
    and n.entity_id in (
      select l.id from public.listings l
      where l.owner_id = v_owner and l.description like '%[ALSOOR-DEMO:%'
    );
  if v_bad <> 0 then
    raise exception 'demo_seed_sent_notifications' using errcode = '23514';
  end if;

  raise notice 'ALSOOR demo listings ready: % leaves, % listings.', v_leaves, v_leaves * 10;
end
$check$;

drop function if exists pg_temp.demo_listing_attributes(uuid, integer, jsonb);

commit;
