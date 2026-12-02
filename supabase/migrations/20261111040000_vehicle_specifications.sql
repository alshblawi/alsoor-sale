-- Optional vehicle specifications and a private inspection attachment.
--
-- Not deployed. Existing listings, numbers, view totals, and media stay as
-- they are. New attributes are optional, so a listing without them remains
-- valid. This file does not move listing numbers or view counters.

alter type public.listing_condition add value if not exists 'scrap';

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options,
  min_value, max_value, is_required, is_filterable, sort_order
)
select child.id, v.key, v.label_en, v.label_ar, v.data_type::public.attribute_data_type,
       v.options::jsonb, v.min_value, v.max_value, false, v.is_filterable, v.sort_order
from (values
  ('payment_method', 'Payment', 'طريقة الدفع', 'select',
    '[{"value":"cash","label_en":"Cash","label_ar":"نقداً"},{"value":"installments","label_en":"Installments","label_ar":"أقساط"},{"value":"both","label_en":"Cash or installments","label_ar":"نقداً أو أقساط"}]',
    null::numeric, null::numeric, true, 7),
  ('origin', 'Origin', 'بلد الصنع', 'multi_select',
    '[{"value":"jp","label_en":"Japan","label_ar":"اليابان"},{"value":"kr","label_en":"South Korea","label_ar":"كوريا الجنوبية"},{"value":"us","label_en":"United States","label_ar":"الولايات المتحدة"},{"value":"de","label_en":"Germany","label_ar":"ألمانيا"},{"value":"gb","label_en":"United Kingdom","label_ar":"المملكة المتحدة"},{"value":"it","label_en":"Italy","label_ar":"إيطاليا"},{"value":"fr","label_en":"France","label_ar":"فرنسا"},{"value":"se","label_en":"Sweden","label_ar":"السويد"},{"value":"cn","label_en":"China","label_ar":"الصين"},{"value":"in","label_en":"India","label_ar":"الهند"},{"value":"other","label_en":"Other","label_ar":"أخرى"}]',
    null, null, true, 20),
  ('mileage_unit', 'Mileage unit', 'وحدة المسافة', 'select',
    '[{"value":"km","label_en":"Kilometers","label_ar":"كيلومتر"},{"value":"mi","label_en":"Miles","label_ar":"ميل"}]',
    null, null, false, 21),
  ('mileage_value', 'Mileage', 'المسافة', 'integer', '[]', 0, 2000000, false, 42),
  ('exterior_color', 'Exterior color', 'اللون الخارجي', 'select',
    '[{"value":"white","label_en":"White","label_ar":"أبيض"},{"value":"black","label_en":"Black","label_ar":"أسود"},{"value":"silver","label_en":"Silver","label_ar":"فضي"},{"value":"grey","label_en":"Grey","label_ar":"رمادي"},{"value":"blue","label_en":"Blue","label_ar":"أزرق"},{"value":"red","label_en":"Red","label_ar":"أحمر"},{"value":"green","label_en":"Green","label_ar":"أخضر"},{"value":"brown","label_en":"Brown","label_ar":"بني"},{"value":"beige","label_en":"Beige","label_ar":"بيج"},{"value":"gold","label_en":"Gold","label_ar":"ذهبي"},{"value":"other","label_en":"Other","label_ar":"أخرى"}]',
    null, null, false, 22),
  ('interior_color', 'Interior color', 'اللون الداخلي', 'select',
    '[{"value":"white","label_en":"White","label_ar":"أبيض"},{"value":"black","label_en":"Black","label_ar":"أسود"},{"value":"silver","label_en":"Silver","label_ar":"فضي"},{"value":"grey","label_en":"Grey","label_ar":"رمادي"},{"value":"blue","label_en":"Blue","label_ar":"أزرق"},{"value":"red","label_en":"Red","label_ar":"أحمر"},{"value":"green","label_en":"Green","label_ar":"أخضر"},{"value":"brown","label_en":"Brown","label_ar":"بني"},{"value":"beige","label_en":"Beige","label_ar":"بيج"},{"value":"gold","label_en":"Gold","label_ar":"ذهبي"},{"value":"other","label_en":"Other","label_ar":"أخرى"}]',
    null, null, false, 23),
  ('body_condition', 'Body condition', 'حالة الهيكل', 'select',
    '[{"value":"excellent","label_en":"Excellent","label_ar":"ممتازة"},{"value":"good","label_en":"Good","label_ar":"جيدة"},{"value":"fair","label_en":"Fair","label_ar":"مقبولة"},{"value":"needs_work","label_en":"Needs work","label_ar":"تحتاج صيانة"}]',
    null, null, false, 24),
  ('seat_material', 'Seat material', 'خامة المقاعد', 'select',
    '[{"value":"fabric","label_en":"Fabric","label_ar":"قماش"},{"value":"leather","label_en":"Leather","label_ar":"جلد"},{"value":"alcantara","label_en":"Alcantara","label_ar":"ألكانتارا"},{"value":"vinyl","label_en":"Vinyl","label_ar":"فينيل"},{"value":"other","label_en":"Other","label_ar":"أخرى"}]',
    null, null, false, 25),
  ('cylinders', 'Cylinders', 'عدد السلندرات', 'integer', '[]', 0, 16, false, 26),
  ('sunroof', 'Sunroof', 'فتحة سقف', 'boolean', '[]', null, null, false, 27),
  ('body_style', 'Body style', 'شكل الهيكل', 'select',
    '[{"value":"sedan","label_en":"Sedan","label_ar":"سيدان"},{"value":"suv","label_en":"SUV","label_ar":"دفع رباعي"},{"value":"coupe","label_en":"Coupe","label_ar":"كوبيه"},{"value":"hatchback","label_en":"Hatchback","label_ar":"هاتشباك"},{"value":"pickup","label_en":"Pickup","label_ar":"بيك أب"},{"value":"van","label_en":"Van","label_ar":"فان"},{"value":"wagon","label_en":"Wagon","label_ar":"ستيشن"},{"value":"other","label_en":"Other","label_ar":"أخرى"}]',
    null, null, false, 28),
  ('parking_sensors', 'Parking sensors', 'حساسات الركن', 'multi_select',
    '[{"value":"front","label_en":"Front","label_ar":"أمام"},{"value":"rear","label_en":"Rear","label_ar":"خلف"},{"value":"camera","label_en":"Camera","label_ar":"كاميرا"}]',
    null, null, false, 29),
  ('airbags', 'Airbags', 'الوسائد الهوائية', 'multi_select',
    '[{"value":"driver","label_en":"Driver","label_ar":"السائق"},{"value":"passenger","label_en":"Passenger","label_ar":"الراكب"},{"value":"side","label_en":"Side","label_ar":"جانبية"},{"value":"curtain","label_en":"Curtain","label_ar":"ستائر"}]',
    null, null, false, 30),
  ('navigation', 'Navigation', 'نظام الملاحة', 'boolean', '[]', null, null, false, 31),
  ('alarm', 'Alarm', 'نظام الإنذار', 'boolean', '[]', null, null, false, 32),
  ('bluetooth', 'Bluetooth', 'بلوتوث', 'boolean', '[]', null, null, false, 33),
  ('carplay', 'Apple CarPlay', 'أبل كار بلاي', 'boolean', '[]', null, null, false, 34),
  ('climate_seats', 'Heated or cooled seats', 'مقاعد تدفئة أو تبريد', 'select',
    '[{"value":"none","label_en":"None","label_ar":"بدون"},{"value":"heated","label_en":"Heated","label_ar":"تدفئة"},{"value":"cooled","label_en":"Cooled","label_ar":"تبريد"},{"value":"both","label_en":"Heated and cooled","label_ar":"تدفئة وتبريد"}]',
    null, null, false, 35),
  ('warranty', 'Warranty', 'الضمان', 'select',
    '[{"value":"none","label_en":"No warranty","label_ar":"بدون ضمان"},{"value":"factory","label_en":"Factory warranty","label_ar":"ضمان المصنع"},{"value":"dealer","label_en":"Dealer warranty","label_ar":"ضمان الوكيل"},{"value":"extended","label_en":"Extended warranty","label_ar":"ضمان ممتد"}]',
    null, null, false, 36),
  ('dealership', 'Dealership', 'الوكالة', 'text', '[]', null, null, false, 37),
  ('full_option', 'Full option', 'فل أوبشن', 'boolean', '[]', null, null, false, 38),
  ('inspection_status', 'Inspection', 'الفحص', 'select',
    '[{"value":"not_inspected","label_en":"Not inspected","label_ar":"بدون فحص"},{"value":"inspected","label_en":"Inspected","label_ar":"مفحوصة"},{"value":"failed","label_en":"Failed inspection","label_ar":"لم تجتز الفحص"}]',
    null, null, true, 39),
  ('urgent_sale', 'Urgent sale', 'بيع مستعجل', 'boolean', '[]', null, null, false, 40),
  ('spec_notes', 'Notes', 'ملاحظات', 'text', '[]', null, null, false, 41)
) as v (key, label_en, label_ar, data_type, options, min_value, max_value, is_filterable, sort_order)
join public.categories parent
  on parent.slug = 'vehicles' and parent.parent_id is null
join public.categories child
  on child.id = parent.id or child.parent_id = parent.id
where not exists (
  select 1 from public.category_attributes existing
  where existing.category_id = child.id and existing.key = v.key
);

create table if not exists public.listing_inspections (
  listing_id uuid primary key references public.listings (id) on delete cascade,
  storage_path text not null check (
    storage_path ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/[^/]+$'
    and storage_path !~ '\.\.'
  ),
  mime_type text not null check (
    mime_type in ('application/pdf', 'image/jpeg', 'image/png', 'image/webp')
  ),
  size_bytes integer not null check (size_bytes > 0 and size_bytes <= 10485760),
  original_name text not null check (char_length(btrim(original_name)) between 1 and 180),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

drop trigger if exists listing_inspections_updated_at on public.listing_inspections;
create trigger listing_inspections_updated_at
  before update on public.listing_inspections
  for each row execute function private.set_updated_at();

alter table public.listing_inspections enable row level security;

revoke all on public.listing_inspections from anon, authenticated;
grant select on public.listing_inspections to anon, authenticated;
grant insert (listing_id, storage_path, mime_type, size_bytes, original_name)
  on public.listing_inspections to authenticated;
grant update (storage_path, mime_type, size_bytes, original_name)
  on public.listing_inspections to authenticated;
grant delete on public.listing_inspections to authenticated;

create or replace function private.can_read_listing_inspection(p_listing_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.listings l
    where l.id = p_listing_id
      and (
        (select private.is_admin())
        or private.can_manage_listing(l.id, 'edit_listings')
        or (l.status in ('active', 'reserved') and l.expires_at > now())
        or (l.status = 'sold' and l.sold_at > now() - interval '30 days')
      )
  )
$$;

revoke all on function private.can_read_listing_inspection(uuid) from public;
grant execute on function private.can_read_listing_inspection(uuid)
  to anon, authenticated;

drop policy if exists "inspection reports follow the listing" on public.listing_inspections;
create policy "inspection reports follow the listing"
  on public.listing_inspections
  for select
  to anon, authenticated
  using (private.can_read_listing_inspection(listing_id));

drop policy if exists "managers add inspection reports" on public.listing_inspections;
create policy "managers add inspection reports"
  on public.listing_inspections
  for insert
  to authenticated
  with check (
    private.can_manage_listing(listing_id, 'edit_listings')
    and storage_path like listing_id::text || '/%'
  );

drop policy if exists "managers replace inspection reports" on public.listing_inspections;
create policy "managers replace inspection reports"
  on public.listing_inspections
  for update
  to authenticated
  using (private.can_manage_listing(listing_id, 'edit_listings'))
  with check (
    private.can_manage_listing(listing_id, 'edit_listings')
    and storage_path like listing_id::text || '/%'
  );

create or replace function private.listing_inspections_cleanup()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'DELETE'
     or (tg_op = 'UPDATE' and new.storage_path is distinct from old.storage_path) then
    perform private.enqueue_storage_cleanup(
      'listing-inspections', old.storage_path, 'inspection_' || lower(tg_op));
  end if;
  return null;
end
$$;

revoke all on function private.listing_inspections_cleanup() from public;
grant execute on function private.listing_inspections_cleanup() to authenticated;

drop trigger if exists listing_inspections_cleanup on public.listing_inspections;
create trigger listing_inspections_cleanup
  after update or delete on public.listing_inspections
  for each row execute function private.listing_inspections_cleanup();

drop policy if exists "managers remove inspection reports" on public.listing_inspections;
create policy "managers remove inspection reports"
  on public.listing_inspections
  for delete
  to authenticated
  using (private.can_manage_listing(listing_id, 'edit_listings'));

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'listing-inspections',
  'listing-inspections',
  false,
  10485760,
  array['application/pdf', 'image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
set public = false,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "4sale inspection read" on storage.objects;
create policy "4sale inspection read" on storage.objects
  for select
  to anon, authenticated
  using (
    bucket_id = 'listing-inspections'
    and name ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/[^/]+$'
    and name !~ '\.\.'
    and private.can_read_listing_inspection(private.try_uuid(private.path_segment(name, 1)))
  );

drop policy if exists "4sale inspection insert" on storage.objects;
create policy "4sale inspection insert" on storage.objects
  for insert
  to authenticated
  with check (
    bucket_id = 'listing-inspections'
    and name ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/[^/]+$'
    and name !~ '\.\.'
    and private.can_write_listing_media(name)
  );

drop policy if exists "4sale inspection update" on storage.objects;
create policy "4sale inspection update" on storage.objects
  for update
  to authenticated
  using (
    bucket_id = 'listing-inspections'
    and name ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/[^/]+$'
    and name !~ '\.\.'
    and private.can_write_listing_media(name)
  )
  with check (
    bucket_id = 'listing-inspections'
    and name ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/[^/]+$'
    and name !~ '\.\.'
    and private.can_write_listing_media(name)
  );

drop policy if exists "4sale inspection delete" on storage.objects;
create policy "4sale inspection delete" on storage.objects
  for delete
  to authenticated
  using (
    bucket_id = 'listing-inspections'
    and name ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/[^/]+$'
    and name !~ '\.\.'
    and private.can_manage_listing(private.try_uuid(private.path_segment(name, 1)), 'edit_listings')
  );
