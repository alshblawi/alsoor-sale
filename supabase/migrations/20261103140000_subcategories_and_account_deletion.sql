-- Subcategories for the 14 existing categories, and account deletion.
-- Existing category rows and their ids are not updated or deleted.
-- Not deployed until approved.
--
-- Rollback, only before any listing uses a subcategory: drop
-- public.delete_own_account(text), then delete the child
-- category_attributes and categories rows (parent_id is not null).
-- listings.category_id and categories.parent_id are ON DELETE RESTRICT, so
-- those deletes fail once a subcategory listing or a deeper child exists.
-- Do not delete the original 14 category rows.

create extension if not exists pgcrypto with schema extensions;

insert into public.categories (slug, parent_id, name_en, name_ar, icon, sort_order)
select v.slug, parent.id, v.name_en, v.name_ar, parent.icon, v.sort_order
from (values
  ('vehicles-cars', 'vehicles', 'Cars', 'سيارات', 1),
  ('vehicles-motorcycles', 'vehicles', 'Motorcycles', 'دراجات نارية', 2),
  ('vehicles-trucks', 'vehicles', 'Trucks', 'شاحنات', 3),
  ('vehicles-boats', 'vehicles', 'Boats', 'قوارب', 4),
  ('vehicles-parts', 'vehicles', 'Parts', 'قطع غيار', 5),
  ('real-estate-apartments', 'real-estate', 'Apartments', 'شقق', 1),
  ('real-estate-villas', 'real-estate', 'Villas', 'فلل', 2),
  ('real-estate-land', 'real-estate', 'Land', 'أراضٍ', 3),
  ('real-estate-offices', 'real-estate', 'Offices', 'مكاتب', 4),
  ('real-estate-chalets', 'real-estate', 'Chalets', 'شاليهات', 5),
  ('electronics-phones', 'electronics', 'Phones', 'هواتف', 1),
  ('electronics-computers', 'electronics', 'Computers', 'أجهزة كمبيوتر', 2),
  ('electronics-tvs', 'electronics', 'TVs and audio', 'تلفزيون وصوتيات', 3),
  ('electronics-cameras', 'electronics', 'Cameras', 'كاميرات', 4),
  ('electronics-gaming', 'electronics', 'Gaming', 'ألعاب', 5),
  ('contracting-construction', 'contracting', 'Construction', 'إنشاءات', 1),
  ('contracting-finishing', 'contracting', 'Finishing', 'تشطيب', 2),
  ('contracting-electrical', 'contracting', 'Electrical', 'كهرباء', 3),
  ('contracting-plumbing', 'contracting', 'Plumbing', 'سباكة', 4),
  ('contracting-materials', 'contracting', 'Materials', 'مواد', 5),
  ('services-maintenance', 'services', 'Maintenance', 'صيانة', 1),
  ('services-cleaning', 'services', 'Cleaning', 'تنظيف', 2),
  ('services-moving', 'services', 'Moving', 'نقل', 3),
  ('services-events', 'services', 'Events', 'مناسبات', 4),
  ('services-other', 'services', 'Other services', 'خدمات أخرى', 5),
  ('camping-tents', 'camping', 'Tents', 'خيام', 1),
  ('camping-grills', 'camping', 'Grills', 'مناقل', 2),
  ('camping-outdoor', 'camping', 'Outdoor furniture', 'أثاث خارجي', 3),
  ('camping-gear', 'camping', 'Camping gear', 'معدات تخييم', 4),
  ('sports-fitness', 'sports', 'Fitness', 'لياقة', 1),
  ('sports-bicycles', 'sports', 'Bicycles', 'دراجات', 2),
  ('sports-teams', 'sports', 'Team sports', 'رياضات جماعية', 3),
  ('sports-water', 'sports', 'Water sports', 'رياضات مائية', 4),
  ('animals-cats', 'animals', 'Cats', 'قطط', 1),
  ('animals-dogs', 'animals', 'Dogs', 'كلاب', 2),
  ('animals-birds', 'animals', 'Birds', 'طيور', 3),
  ('animals-livestock', 'animals', 'Livestock', 'مواشٍ', 4),
  ('animals-supplies', 'animals', 'Supplies', 'مستلزمات', 5),
  ('fashion-clothing', 'fashion-family', 'Clothing', 'ملابس', 1),
  ('fashion-shoes', 'fashion-family', 'Shoes', 'أحذية', 2),
  ('fashion-bags', 'fashion-family', 'Bags', 'حقائب', 3),
  ('fashion-kids', 'fashion-family', 'Kids', 'أطفال', 4),
  ('fashion-accessories', 'fashion-family', 'Accessories', 'إكسسوارات', 5),
  ('gifts-flowers', 'gifts', 'Flowers', 'ورود', 1),
  ('gifts-occasions', 'gifts', 'Occasions', 'مناسبات', 2),
  ('gifts-personalized', 'gifts', 'Personalized', 'مخصصة', 3),
  ('gifts-sets', 'gifts', 'Gift sets', 'أطقم هدايا', 4),
  ('furniture-living', 'furniture', 'Living room', 'غرفة المعيشة', 1),
  ('furniture-bedroom', 'furniture', 'Bedroom', 'غرفة النوم', 2),
  ('furniture-dining', 'furniture', 'Dining', 'سفرة', 3),
  ('furniture-office', 'furniture', 'Office', 'مكتب', 4),
  ('furniture-outdoor', 'furniture', 'Outdoor', 'خارجي', 5),
  ('jobs-full-time', 'jobs', 'Full time', 'دوام كامل', 1),
  ('jobs-part-time', 'jobs', 'Part time', 'دوام جزئي', 2),
  ('jobs-freelance', 'jobs', 'Freelance', 'عمل حر', 3),
  ('jobs-remote', 'jobs', 'Remote', 'عن بعد', 4),
  ('education-tutoring', 'education', 'Tutoring', 'دروس خصوصية', 1),
  ('education-courses', 'education', 'Courses', 'دورات', 2),
  ('education-books', 'education', 'Books', 'كتب', 3),
  ('education-supplies', 'education', 'School supplies', 'قرطاسية', 4),
  ('miscellaneous-collectibles', 'miscellaneous', 'Collectibles', 'مقتنيات', 1),
  ('miscellaneous-tools', 'miscellaneous', 'Tools', 'أدوات', 2),
  ('miscellaneous-free', 'miscellaneous', 'Free items', 'أشياء مجانية', 3),
  ('miscellaneous-other', 'miscellaneous', 'Other', 'أخرى', 4)
) as v (slug, parent_slug, name_en, name_ar, sort_order)
join public.categories parent on parent.slug = v.parent_slug and parent.parent_id is null
on conflict (slug) do nothing;

-- Child categories use the same attribute rules as their parent so a listing
-- filed under a subcategory still validates the existing required details.
insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, unit,
  min_value, max_value, is_required, is_filterable, sort_order, is_active
)
select child.id, a.key, a.label_en, a.label_ar, a.data_type, a.options, a.unit,
       a.min_value, a.max_value, a.is_required, a.is_filterable, a.sort_order, a.is_active
from public.categories child
join public.categories parent on parent.id = child.parent_id and parent.parent_id is null
join public.category_attributes a on a.category_id = parent.id
on conflict (category_id, key) do nothing;

-- Published company listings cannot change owner_id. Account deletion is the
-- one trusted path that moves a staff member's company listings to the
-- company owner before the profile cascades. Client roles still cannot
-- change owner_id: private.protect_columns rejects them first.
create or replace function private.listings_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_fingerprint text;
  -- Clients cannot write owner_id (column grant and protect_columns). This
  -- flag lets the account-deletion function move a company listing.
  v_reassign boolean := current_setting('private.account_deletion', true) = 'reassign';
begin
  if new.city_id is not null and not exists (
    select 1 from public.cities c where c.id = new.city_id and c.country_id = new.country_id
  ) then
    raise exception 'city_not_in_country' using errcode = '23514';
  end if;
  if new.district_id is not null and (new.city_id is null or not exists (
    select 1 from public.districts d where d.id = new.district_id and d.city_id = new.city_id
  )) then
    raise exception 'district_not_in_city' using errcode = '23514';
  end if;
  new.latitude := round(new.latitude, 3);
  new.longitude := round(new.longitude, 3);

  if tg_op = 'INSERT' or new.category_id is distinct from old.category_id then
    if not exists (select 1 from public.categories c where c.id = new.category_id and c.is_active) then
      raise exception 'category_not_available' using errcode = '23514';
    end if;
  end if;

  if tg_op = 'UPDATE' and old.status <> 'draft' and (
       new.category_id is distinct from old.category_id
       or new.country_id is distinct from old.country_id
       or new.company_id is distinct from old.company_id
       or (new.owner_id is distinct from old.owner_id and not v_reassign)) then
    raise exception 'listing_core_fields_locked' using errcode = '23514',
      detail = 'Category, country and seller can only change while the listing is a draft.';
  end if;

  perform private.validate_listing_attributes(new.category_id, new.attributes, new.status <> 'draft');

  if new.status in ('draft', 'active', 'reserved', 'expired') then
    v_fingerprint := md5(private.normalize_search_text(new.title) || '|' || private.normalize_search_text(new.description));
    if exists (
      select 1 from public.listings o
      where o.owner_id = new.owner_id
        and o.id <> new.id
        and o.content_fingerprint = v_fingerprint
        and o.status in ('draft', 'active', 'reserved', 'expired')
    ) then
      raise exception 'duplicate_listing' using errcode = '23505',
        detail = 'You already have a listing with the same title and description.';
    end if;
  end if;

  if tg_op = 'INSERT' then
    perform private.assert_active_user(new.owner_id);
    perform private.enforce_rate_limit('listing_create', 30, interval '1 hour');
    if (select count(*) from public.listings o where o.owner_id = new.owner_id and o.status = 'draft') >= 50 then
      raise exception 'too_many_drafts' using errcode = '23514';
    end if;
    if new.company_id is not null and not private.company_can_publish(new.company_id) then
      raise exception 'company_cannot_publish' using errcode = '23514',
        detail = 'The company must be approved and hold an unexpired, verified license.';
    end if;
  else
    if old.status <> 'draft' and row(new.title, new.description, new.price_kwd, new.is_negotiable,
           new.condition, new.attributes, new.city_id, new.district_id, new.latitude, new.longitude)
         is distinct from row(old.title, old.description, old.price_kwd, old.is_negotiable,
           old.condition, old.attributes, old.city_id, old.district_id, old.latitude, old.longitude) then
      new.edited_at := now();
    end if;
    if new.status is distinct from old.status then
      new.status_changed_at := now();
      if new.status = 'sold' then
        new.sold_at := now();
      elsif new.status = 'removed' then
        new.removed_at := now();
      end if;
    end if;
  end if;

  if new.status in ('active', 'reserved')
     and (tg_op = 'INSERT' or old.status not in ('active', 'reserved')) then
    perform private.assert_listing_publishable(new.owner_id, new.company_id, new.id);
  end if;
  return new;
end
$$;

-- Deletes only auth.uid() after the password matches that user's hash.
-- Personal rows cascade with the profile. Company listings filed by a staff
-- member move to the company owner. A company owner and the administrator
-- are refused, so those rows stay.
create or replace function public.delete_own_account(p_password text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_constraint text;
begin
  if v_uid is null or coalesce(auth.role(), '') is distinct from 'authenticated' then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;
  if p_password is null or char_length(p_password) < 1 or char_length(p_password) > 72
     or not exists (
       select 1 from auth.users u
       where u.id = v_uid
         and u.encrypted_password is not null
         and u.encrypted_password = extensions.crypt(p_password, u.encrypted_password)
     ) then
    raise exception 'invalid_credentials' using errcode = '42501';
  end if;
  if exists (select 1 from private.admin_users a where a.user_id = v_uid) then
    raise exception 'account_is_admin' using errcode = '23514';
  end if;
  if exists (select 1 from public.companies c where c.owner_id = v_uid) then
    raise exception 'owns_company' using errcode = '23503';
  end if;

  perform set_config('private.account_deletion', 'reassign', true);
  update public.listings l
  set owner_id = c.owner_id
  from public.companies c
  where l.company_id = c.id
    and l.owner_id = v_uid
    and c.owner_id is distinct from v_uid;

  delete from auth.users where id = v_uid;
  if not found then
    raise exception 'account_missing' using errcode = 'P0002';
  end if;
exception
  when foreign_key_violation then
    get stacked diagnostics v_constraint = constraint_name;
    if v_constraint = 'companies_owner_id_fkey' then
      raise exception 'owns_company' using errcode = '23503';
    end if;
    raise;
end
$$;

alter function public.delete_own_account(text) owner to postgres;
revoke all on function public.delete_own_account(text) from public, anon, authenticated, service_role;
grant execute on function public.delete_own_account(text) to authenticated;
