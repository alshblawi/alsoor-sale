-- forsale · 0200 · GCC locations and categories
-- Reference data is publicly readable; only the administrator may change it.

-- ---------------------------------------------------------------------------
-- Locations
-- ---------------------------------------------------------------------------

create table public.countries (
  id uuid primary key default gen_random_uuid(),
  code text not null unique check (code ~ '^[A-Z]{2}$'),
  name_en text not null check (char_length(name_en) between 1 and 80),
  name_ar text not null check (char_length(name_ar) between 1 and 80),
  phone_code text not null check (phone_code ~ '^\+[0-9]{1,4}$'),
  -- Local currency for reference only; all listing prices are stored in KWD.
  local_currency_code text not null check (local_currency_code ~ '^[A-Z]{3}$'),
  sort_order smallint not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.cities (
  id uuid primary key default gen_random_uuid(),
  country_id uuid not null references public.countries (id) on delete restrict,
  slug text not null check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  name_en text not null check (char_length(name_en) between 1 and 80),
  name_ar text not null check (char_length(name_ar) between 1 and 80),
  sort_order smallint not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (country_id, slug)
);

create table public.districts (
  id uuid primary key default gen_random_uuid(),
  city_id uuid not null references public.cities (id) on delete restrict,
  slug text not null check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  name_en text not null check (char_length(name_en) between 1 and 80),
  name_ar text not null check (char_length(name_ar) between 1 and 80),
  sort_order smallint not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (city_id, slug)
);

create index cities_country_idx on public.cities (country_id, sort_order);
create index districts_city_idx on public.districts (city_id, sort_order);

-- ---------------------------------------------------------------------------
-- Categories and category-specific attributes
-- ---------------------------------------------------------------------------

create table public.categories (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  parent_id uuid references public.categories (id) on delete restrict,
  name_en text not null check (char_length(name_en) between 1 and 80),
  name_ar text not null check (char_length(name_ar) between 1 and 80),
  icon text,
  sort_order smallint not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (parent_id is distinct from id)
);

create index categories_parent_idx on public.categories (parent_id, sort_order);

create type public.attribute_data_type as enum (
  'text', 'integer', 'number', 'boolean', 'select', 'multi_select', 'date'
);

create table public.category_attributes (
  id uuid primary key default gen_random_uuid(),
  category_id uuid not null references public.categories (id) on delete cascade,
  key text not null check (key ~ '^[a-z][a-z0-9_]{0,39}$'),
  label_en text not null,
  label_ar text not null,
  data_type public.attribute_data_type not null,
  -- For select / multi_select: [{"value": "...", "label_en": "...", "label_ar": "..."}]
  options jsonb not null default '[]'::jsonb check (jsonb_typeof(options) = 'array'),
  unit text,
  min_value numeric,
  max_value numeric,
  is_required boolean not null default false,
  is_filterable boolean not null default false,
  sort_order smallint not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (category_id, key),
  check (min_value is null or max_value is null or min_value <= max_value),
  check (data_type not in ('select', 'multi_select') or jsonb_array_length(options) > 0)
);

-- Validates a listing's `attributes` object against the category definition.
-- Unknown keys and wrong types are always rejected; required attributes are
-- only enforced when p_require_all is true (i.e. when publishing).
create function private.validate_listing_attributes(
  p_category_id uuid,
  p_attributes jsonb,
  p_require_all boolean
)
returns void
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_key text;
  v_value jsonb;
  v_def public.category_attributes;
  v_number numeric;
  v_item jsonb;
begin
  if p_attributes is null or jsonb_typeof(p_attributes) <> 'object' then
    raise exception 'invalid_attributes' using errcode = '23514', detail = 'attributes must be a JSON object.';
  end if;

  for v_key, v_value in select * from jsonb_each(p_attributes) loop
    select * into v_def
    from public.category_attributes a
    where a.category_id = p_category_id and a.key = v_key and a.is_active;

    if not found then
      raise exception 'invalid_attributes' using errcode = '23514',
        detail = format('Unknown attribute "%s" for this category.', v_key);
    end if;

    if jsonb_typeof(v_value) = 'null' then
      continue;
    end if;

    case v_def.data_type
      when 'text' then
        if jsonb_typeof(v_value) <> 'string' or char_length(v_value #>> '{}') > 200 then
          raise exception 'invalid_attributes' using errcode = '23514',
            detail = format('"%s" must be text of at most 200 characters.', v_key);
        end if;
      when 'integer', 'number' then
        if jsonb_typeof(v_value) <> 'number' then
          raise exception 'invalid_attributes' using errcode = '23514',
            detail = format('"%s" must be a number.', v_key);
        end if;
        v_number := (v_value #>> '{}')::numeric;
        if v_def.data_type = 'integer' and v_number <> trunc(v_number) then
          raise exception 'invalid_attributes' using errcode = '23514',
            detail = format('"%s" must be a whole number.', v_key);
        end if;
        if (v_def.min_value is not null and v_number < v_def.min_value)
           or (v_def.max_value is not null and v_number > v_def.max_value) then
          raise exception 'invalid_attributes' using errcode = '23514',
            detail = format('"%s" is out of range.', v_key);
        end if;
      when 'boolean' then
        if jsonb_typeof(v_value) <> 'boolean' then
          raise exception 'invalid_attributes' using errcode = '23514',
            detail = format('"%s" must be true or false.', v_key);
        end if;
      when 'select' then
        if jsonb_typeof(v_value) <> 'string' or not exists (
          select 1 from jsonb_array_elements(v_def.options) o where o ->> 'value' = v_value #>> '{}'
        ) then
          raise exception 'invalid_attributes' using errcode = '23514',
            detail = format('"%s" has an unsupported value.', v_key);
        end if;
      when 'multi_select' then
        if jsonb_typeof(v_value) <> 'array' or jsonb_array_length(v_value) > 20 then
          raise exception 'invalid_attributes' using errcode = '23514',
            detail = format('"%s" must be a list of options.', v_key);
        end if;
        for v_item in select * from jsonb_array_elements(v_value) loop
          if jsonb_typeof(v_item) <> 'string' or not exists (
            select 1 from jsonb_array_elements(v_def.options) o where o ->> 'value' = v_item #>> '{}'
          ) then
            raise exception 'invalid_attributes' using errcode = '23514',
              detail = format('"%s" has an unsupported value.', v_key);
          end if;
        end loop;
      when 'date' then
        if jsonb_typeof(v_value) <> 'string' or (v_value #>> '{}') !~ '^\d{4}-\d{2}-\d{2}$' then
          raise exception 'invalid_attributes' using errcode = '23514',
            detail = format('"%s" must be a date (YYYY-MM-DD).', v_key);
        end if;
        perform (v_value #>> '{}')::date;
    end case;
  end loop;

  if p_require_all then
    select a.key into v_key
    from public.category_attributes a
    where a.category_id = p_category_id
      and a.is_active
      and a.is_required
      and coalesce(jsonb_typeof(p_attributes -> a.key), 'null') = 'null'
    limit 1;
    if v_key is not null then
      raise exception 'missing_required_attribute' using errcode = '23514',
        detail = format('Attribute "%s" is required.', v_key);
    end if;
  end if;
end
$$;

-- ---------------------------------------------------------------------------
-- Triggers, RLS and grants
-- ---------------------------------------------------------------------------

create trigger countries_updated_at before update on public.countries
  for each row execute function private.set_updated_at();
create trigger cities_updated_at before update on public.cities
  for each row execute function private.set_updated_at();
create trigger districts_updated_at before update on public.districts
  for each row execute function private.set_updated_at();
create trigger categories_updated_at before update on public.categories
  for each row execute function private.set_updated_at();
create trigger category_attributes_updated_at before update on public.category_attributes
  for each row execute function private.set_updated_at();

alter table public.countries enable row level security;
alter table public.cities enable row level security;
alter table public.districts enable row level security;
alter table public.categories enable row level security;
alter table public.category_attributes enable row level security;

revoke all on public.countries, public.cities, public.districts,
  public.categories, public.category_attributes from anon, authenticated;
grant select on public.countries, public.cities, public.districts,
  public.categories, public.category_attributes to anon, authenticated;
grant insert, update, delete on public.countries, public.cities, public.districts,
  public.categories, public.category_attributes to authenticated;

create policy "active countries are public" on public.countries for select
  to anon, authenticated using (is_active or (select private.is_admin()));
create policy "admin manages countries" on public.countries for all
  to authenticated using ((select private.is_admin())) with check ((select private.is_admin()));

create policy "active cities are public" on public.cities for select
  to anon, authenticated using (is_active or (select private.is_admin()));
create policy "admin manages cities" on public.cities for all
  to authenticated using ((select private.is_admin())) with check ((select private.is_admin()));

create policy "active districts are public" on public.districts for select
  to anon, authenticated using (is_active or (select private.is_admin()));
create policy "admin manages districts" on public.districts for all
  to authenticated using ((select private.is_admin())) with check ((select private.is_admin()));

create policy "active categories are public" on public.categories for select
  to anon, authenticated using (is_active or (select private.is_admin()));
create policy "admin manages categories" on public.categories for all
  to authenticated using ((select private.is_admin())) with check ((select private.is_admin()));

create policy "active category attributes are public" on public.category_attributes for select
  to anon, authenticated using (is_active or (select private.is_admin()));
create policy "admin manages category attributes" on public.category_attributes for all
  to authenticated using ((select private.is_admin())) with check ((select private.is_admin()));

-- ---------------------------------------------------------------------------
-- Seed data
-- ---------------------------------------------------------------------------

insert into public.countries (code, name_en, name_ar, phone_code, local_currency_code, sort_order) values
  ('KW', 'Kuwait', 'الكويت', '+965', 'KWD', 1),
  ('SA', 'Saudi Arabia', 'المملكة العربية السعودية', '+966', 'SAR', 2),
  ('AE', 'United Arab Emirates', 'الإمارات العربية المتحدة', '+971', 'AED', 3),
  ('QA', 'Qatar', 'قطر', '+974', 'QAR', 4),
  ('BH', 'Bahrain', 'البحرين', '+973', 'BHD', 5),
  ('OM', 'Oman', 'عُمان', '+968', 'OMR', 6);

insert into public.cities (country_id, slug, name_en, name_ar, sort_order)
select c.id, v.slug, v.name_en, v.name_ar, v.sort_order
from (values
  ('KW', 'capital', 'Capital (Kuwait City)', 'العاصمة', 1),
  ('KW', 'hawalli', 'Hawalli', 'حولي', 2),
  ('KW', 'farwaniya', 'Farwaniya', 'الفروانية', 3),
  ('KW', 'ahmadi', 'Ahmadi', 'الأحمدي', 4),
  ('KW', 'jahra', 'Jahra', 'الجهراء', 5),
  ('KW', 'mubarak-al-kabeer', 'Mubarak Al-Kabeer', 'مبارك الكبير', 6),
  ('SA', 'riyadh', 'Riyadh', 'الرياض', 1),
  ('SA', 'jeddah', 'Jeddah', 'جدة', 2),
  ('SA', 'makkah', 'Makkah', 'مكة المكرمة', 3),
  ('SA', 'madinah', 'Madinah', 'المدينة المنورة', 4),
  ('SA', 'dammam', 'Dammam', 'الدمام', 5),
  ('SA', 'khobar', 'Al Khobar', 'الخبر', 6),
  ('SA', 'dhahran', 'Dhahran', 'الظهران', 7),
  ('SA', 'taif', 'Taif', 'الطائف', 8),
  ('SA', 'tabuk', 'Tabuk', 'تبوك', 9),
  ('SA', 'abha', 'Abha', 'أبها', 10),
  ('AE', 'abu-dhabi', 'Abu Dhabi', 'أبوظبي', 1),
  ('AE', 'dubai', 'Dubai', 'دبي', 2),
  ('AE', 'sharjah', 'Sharjah', 'الشارقة', 3),
  ('AE', 'ajman', 'Ajman', 'عجمان', 4),
  ('AE', 'umm-al-quwain', 'Umm Al Quwain', 'أم القيوين', 5),
  ('AE', 'ras-al-khaimah', 'Ras Al Khaimah', 'رأس الخيمة', 6),
  ('AE', 'fujairah', 'Fujairah', 'الفجيرة', 7),
  ('AE', 'al-ain', 'Al Ain', 'العين', 8),
  ('QA', 'doha', 'Doha', 'الدوحة', 1),
  ('QA', 'al-rayyan', 'Al Rayyan', 'الريان', 2),
  ('QA', 'al-wakrah', 'Al Wakrah', 'الوكرة', 3),
  ('QA', 'al-khor', 'Al Khor', 'الخور', 4),
  ('QA', 'umm-salal', 'Umm Salal', 'أم صلال', 5),
  ('BH', 'manama', 'Manama', 'المنامة', 1),
  ('BH', 'muharraq', 'Muharraq', 'المحرق', 2),
  ('BH', 'riffa', 'Riffa', 'الرفاع', 3),
  ('BH', 'hamad-town', 'Hamad Town', 'مدينة حمد', 4),
  ('BH', 'isa-town', 'Isa Town', 'مدينة عيسى', 5),
  ('OM', 'muscat', 'Muscat', 'مسقط', 1),
  ('OM', 'salalah', 'Salalah', 'صلالة', 2),
  ('OM', 'sohar', 'Sohar', 'صحار', 3),
  ('OM', 'nizwa', 'Nizwa', 'نزوى', 4),
  ('OM', 'sur', 'Sur', 'صور', 5)
) as v (country_code, slug, name_en, name_ar, sort_order)
join public.countries c on c.code = v.country_code;

-- Slugs match AdCategory.slug in the Flutter app and must stay stable.
insert into public.categories (slug, name_en, name_ar, icon, sort_order) values
  ('vehicles', 'Vehicles', 'المركبات', 'directions_car', 1),
  ('real-estate', 'Real Estate', 'العقارات', 'apartment', 2),
  ('electronics', 'Electronics', 'الإلكترونيات', 'devices', 3),
  ('contracting', 'Contracting', 'المقاولات', 'construction', 4),
  ('services', 'Services', 'الخدمات', 'handyman', 5),
  ('camping', 'Camping', 'التخييم', 'cabin', 6),
  ('sports', 'Sports', 'الرياضة', 'sports_soccer', 7),
  ('animals', 'Animals', 'الحيوانات', 'pets', 8),
  ('fashion-family', 'Fashion & Family', 'الأزياء والعائلة', 'checkroom', 9),
  ('gifts', 'Gifts', 'الهدايا', 'card_giftcard', 10),
  ('furniture', 'Furniture', 'الأثاث', 'chair', 11),
  ('jobs', 'Jobs', 'الوظائف', 'work', 12),
  ('education', 'Education', 'التعليم', 'school', 13),
  ('miscellaneous', 'Miscellaneous', 'متفرقات', 'category', 14);

insert into public.category_attributes
  (category_id, key, label_en, label_ar, data_type, options, unit, min_value, max_value, is_required, is_filterable, sort_order)
select c.id, v.key, v.label_en, v.label_ar, v.data_type::public.attribute_data_type,
       v.options::jsonb, v.unit, v.min_value, v.max_value, v.is_required, v.is_filterable, v.sort_order
from (values
  ('vehicles', 'make', 'Make', 'الشركة المصنعة', 'text', '[]', null, null::numeric, null::numeric, true, true, 1),
  ('vehicles', 'model', 'Model', 'الطراز', 'text', '[]', null, null, null, true, true, 2),
  ('vehicles', 'year', 'Year', 'سنة الصنع', 'integer', '[]', null, 1950, 2100, true, true, 3),
  ('vehicles', 'mileage_km', 'Mileage', 'المسافة المقطوعة', 'integer', '[]', 'km', 0, 2000000, false, true, 4),
  ('vehicles', 'transmission', 'Transmission', 'ناقل الحركة', 'select',
    '[{"value":"automatic","label_en":"Automatic","label_ar":"أوتوماتيك"},{"value":"manual","label_en":"Manual","label_ar":"عادي"}]',
    null, null, null, false, true, 5),
  ('vehicles', 'fuel_type', 'Fuel type', 'نوع الوقود', 'select',
    '[{"value":"petrol","label_en":"Petrol","label_ar":"بنزين"},{"value":"diesel","label_en":"Diesel","label_ar":"ديزل"},{"value":"hybrid","label_en":"Hybrid","label_ar":"هايبرد"},{"value":"electric","label_en":"Electric","label_ar":"كهربائي"}]',
    null, null, null, false, true, 6),
  ('real-estate', 'listing_purpose', 'Purpose', 'الغرض', 'select',
    '[{"value":"sale","label_en":"For sale","label_ar":"للبيع"},{"value":"rent","label_en":"For rent","label_ar":"للإيجار"},{"value":"exchange","label_en":"For exchange","label_ar":"للبدل"}]',
    null, null, null, true, true, 1),
  ('real-estate', 'property_type', 'Property type', 'نوع العقار', 'select',
    '[{"value":"apartment","label_en":"Apartment","label_ar":"شقة"},{"value":"villa","label_en":"Villa","label_ar":"فيلا"},{"value":"house","label_en":"House","label_ar":"بيت"},{"value":"land","label_en":"Land","label_ar":"أرض"},{"value":"office","label_en":"Office","label_ar":"مكتب"},{"value":"shop","label_en":"Shop","label_ar":"محل"},{"value":"building","label_en":"Building","label_ar":"عمارة"},{"value":"chalet","label_en":"Chalet","label_ar":"شاليه"}]',
    null, null, null, true, true, 2),
  ('real-estate', 'bedrooms', 'Bedrooms', 'غرف النوم', 'integer', '[]', null, 0, 50, false, true, 3),
  ('real-estate', 'bathrooms', 'Bathrooms', 'الحمامات', 'integer', '[]', null, 0, 50, false, true, 4),
  ('real-estate', 'area_sqm', 'Area', 'المساحة', 'number', '[]', 'm²', 1, 10000000, false, true, 5),
  ('real-estate', 'furnished', 'Furnished', 'مفروش', 'boolean', '[]', null, null, null, false, true, 6),
  ('electronics', 'brand', 'Brand', 'العلامة التجارية', 'text', '[]', null, null, null, false, true, 1),
  ('animals', 'animal_type', 'Animal type', 'نوع الحيوان', 'text', '[]', null, null, null, false, true, 1),
  ('animals', 'age_months', 'Age', 'العمر', 'integer', '[]', 'months', 0, 600, false, true, 2),
  ('fashion-family', 'audience', 'For', 'الفئة', 'select',
    '[{"value":"men","label_en":"Men","label_ar":"رجالي"},{"value":"women","label_en":"Women","label_ar":"نسائي"},{"value":"kids","label_en":"Kids","label_ar":"أطفال"},{"value":"unisex","label_en":"Unisex","label_ar":"للجنسين"}]',
    null, null, null, false, true, 1),
  ('fashion-family', 'size', 'Size', 'المقاس', 'text', '[]', null, null, null, false, true, 2),
  ('furniture', 'material', 'Material', 'الخامة', 'text', '[]', null, null, null, false, false, 1)
) as v (category_slug, key, label_en, label_ar, data_type, options, unit, min_value, max_value, is_required, is_filterable, sort_order)
join public.categories c on c.slug = v.category_slug;
