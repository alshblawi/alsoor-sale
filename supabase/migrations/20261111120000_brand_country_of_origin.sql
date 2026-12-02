-- Optional brand country of origin for car listings.
--
-- Not deployed. Existing listings, specifications, numbers, and view counters
-- are not updated. The attribute is optional, so a car without it stays valid.
-- Motorcycles, boats, trucks, parts, and other non-car categories do not
-- receive it. Listing RLS is unchanged: a seller can store the value only on
-- a listing they can already edit, and only when it is one of the documented
-- countries for that marque.

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options,
  is_required, is_filterable, sort_order
)
select category.id, 'manufacturer_origin',
       'Brand Country of Origin', 'بلد منشأ الماركة',
       'select'::public.attribute_data_type,
       $options$[
         {"value":"us","label_en":"United States","label_ar":"الولايات المتحدة"},
         {"value":"jp","label_en":"Japan","label_ar":"اليابان"},
         {"value":"de","label_en":"Germany","label_ar":"ألمانيا"},
         {"value":"cn","label_en":"China","label_ar":"الصين"},
         {"value":"kr","label_en":"South Korea","label_ar":"كوريا الجنوبية"},
         {"value":"gb","label_en":"United Kingdom","label_ar":"المملكة المتحدة"},
         {"value":"se","label_en":"Sweden","label_ar":"السويد"},
         {"value":"it","label_en":"Italy","label_ar":"إيطاليا"},
         {"value":"fr","label_en":"France","label_ar":"فرنسا"},
         {"value":"es","label_en":"Spain","label_ar":"إسبانيا"},
         {"value":"cz","label_en":"Czechia","label_ar":"التشيك"},
         {"value":"ro","label_en":"Romania","label_ar":"رومانيا"}
       ]$options$::jsonb,
       false, false, 4
from public.categories category
where category.slug in (
  'vehicles-cars',
  'vehicles-new-cars',
  'vehicles-used-cars',
  'vehicles-classic-cars',
  'vehicles-scrap-cars'
)
and not exists (
  select 1 from public.category_attributes existing
  where existing.category_id = category.id
    and existing.key = 'manufacturer_origin'
);

create function private.normalize_vehicle_brand(p_value text)
returns text
language plpgsql
immutable
set search_path = ''
as $$
declare
  v text := lower(btrim(coalesce(p_value, '')));
begin
  v := regexp_replace(v, U&'[\064B-\0652\0670]', '', 'g');
  v := translate(v, 'أإآىةؤئ', 'ااايهوي');
  v := replace(v, '&', ' and ');
  v := regexp_replace(v, U&'[^a-z0-9\0600-\06FF]+', ' ', 'g');
  v := regexp_replace(btrim(v), '\s+', ' ', 'g');
  return v;
end
$$;

create function private.brand_origin_allowed(p_make text, p_origin text)
returns boolean
language sql
stable
set search_path = ''
as $$
  select case
    when p_origin is null or btrim(p_origin) = '' then true
    else exists (
      select 1
      from (values
    ('toyota', array['jp']),
    ('تويوتا', array['jp']),
    ('honda', array['jp']),
    ('هوندا', array['jp']),
    ('nissan', array['jp']),
    ('نيسان', array['jp']),
    ('lexus', array['jp']),
    ('لكزس', array['jp']),
    ('mazda', array['jp']),
    ('مازدا', array['jp']),
    ('subaru', array['jp']),
    ('سوبارو', array['jp']),
    ('mitsubishi', array['jp']),
    ('ميتسوبيشي', array['jp']),
    ('suzuki', array['jp']),
    ('سوزوكي', array['jp']),
    ('hyundai', array['kr']),
    ('هيونداي', array['kr']),
    ('kia', array['kr']),
    ('كيا', array['kr']),
    ('genesis', array['kr']),
    ('جينيسيس', array['kr']),
    ('infiniti', array['jp']),
    ('إنفينيتي', array['jp']),
    ('انفينيتي', array['jp']),
    ('daihatsu', array['jp']),
    ('دايهاتسو', array['jp']),
    ('isuzu', array['jp']),
    ('إيسوزو', array['jp']),
    ('ايسوزو', array['jp']),
    ('ford', array['us']),
    ('فورد', array['us']),
    ('chevrolet', array['us']),
    ('chevy', array['us']),
    ('شيفروليه', array['us']),
    ('شفروليه', array['us']),
    ('tesla', array['us']),
    ('تسلا', array['us']),
    ('gmc', array['us']),
    ('جي ام سي', array['us']),
    ('جي إم سي', array['us']),
    ('cadillac', array['us']),
    ('كاديلاك', array['us']),
    ('jeep', array['us']),
    ('جيب', array['us']),
    ('dodge', array['us']),
    ('دودج', array['us']),
    ('chrysler', array['us']),
    ('كرايسلر', array['us']),
    ('lincoln', array['us']),
    ('لينكولن', array['us']),
    ('ram', array['us']),
    ('رام', array['us']),
    ('buick', array['us']),
    ('بيويك', array['us']),
    ('rivian', array['us']),
    ('ريفيان', array['us']),
    ('lucid', array['us']),
    ('لوسيد', array['us']),
    ('byd', array['cn']),
    ('بي واي دي', array['cn']),
    ('geely', array['cn']),
    ('جيلي', array['cn']),
    ('chery', array['cn']),
    ('شيري', array['cn']),
    ('haval', array['cn']),
    ('هافال', array['cn']),
    ('great wall', array['cn']),
    ('gwm', array['cn']),
    ('جريت وول', array['cn']),
    ('changan', array['cn']),
    ('شانجان', array['cn']),
    ('hongqi', array['cn']),
    ('هونشي', array['cn']),
    ('nio', array['cn']),
    ('نيو', array['cn']),
    ('xpeng', array['cn']),
    ('إكس بنج', array['cn']),
    ('اكس بنج', array['cn']),
    ('li auto', array['cn']),
    ('لي أوتو', array['cn']),
    ('لي اوتو', array['cn']),
    ('zeekr', array['cn']),
    ('زيكر', array['cn']),
    ('jetour', array['cn']),
    ('جيتور', array['cn']),
    ('omoda', array['cn']),
    ('أومودا', array['cn']),
    ('اومودا', array['cn']),
    ('bmw', array['de']),
    ('بي ام دبليو', array['de']),
    ('بي إم دبليو', array['de']),
    ('mercedes', array['de']),
    ('mercedes-benz', array['de']),
    ('mercedes benz', array['de']),
    ('مرسيدس', array['de']),
    ('مرسيدس بنز', array['de']),
    ('volkswagen', array['de']),
    ('vw', array['de']),
    ('فولكسفاغن', array['de']),
    ('فولكس فاجن', array['de']),
    ('audi', array['de']),
    ('أودي', array['de']),
    ('اودي', array['de']),
    ('porsche', array['de']),
    ('بورشه', array['de']),
    ('opel', array['de']),
    ('أوبل', array['de']),
    ('اوبل', array['de']),
    ('maybach', array['de']),
    ('مايباخ', array['de']),
    ('volvo', array['se']),
    ('فولفو', array['se']),
    ('saab', array['se']),
    ('ساب', array['se']),
    ('koenigsegg', array['se']),
    ('كونيجسيج', array['se']),
    ('polestar', array['se']),
    ('بولستار', array['se']),
    ('ferrari', array['it']),
    ('فيراري', array['it']),
    ('lamborghini', array['it']),
    ('لامبورغيني', array['it']),
    ('لامبورجيني', array['it']),
    ('maserati', array['it']),
    ('مازيراتي', array['it']),
    ('alfa romeo', array['it']),
    ('alfa-romeo', array['it']),
    ('ألفا روميو', array['it']),
    ('الفا روميو', array['it']),
    ('fiat', array['it']),
    ('فيات', array['it']),
    ('pagani', array['it']),
    ('باجاني', array['it']),
    ('peugeot', array['fr']),
    ('بيجو', array['fr']),
    ('citroen', array['fr']),
    ('citroën', array['fr']),
    ('ستروين', array['fr']),
    ('سيتروين', array['fr']),
    ('renault', array['fr']),
    ('رينو', array['fr']),
    ('ds', array['fr']),
    ('دي اس', array['fr']),
    ('bugatti', array['fr']),
    ('بوجاتي', array['fr']),
    ('alpine', array['fr']),
    ('ألبين', array['fr']),
    ('البين', array['fr']),
    ('land rover', array['gb']),
    ('land-rover', array['gb']),
    ('لاند روفر', array['gb']),
    ('jaguar', array['gb']),
    ('جاكوار', array['gb']),
    ('bentley', array['gb']),
    ('بنتلي', array['gb']),
    ('rolls-royce', array['gb']),
    ('rolls royce', array['gb']),
    ('رولز رويس', array['gb']),
    ('aston martin', array['gb']),
    ('aston-martin', array['gb']),
    ('أستون مارتن', array['gb']),
    ('استون مارتن', array['gb']),
    ('mclaren', array['gb']),
    ('مكلارين', array['gb']),
    ('mini', array['gb']),
    ('ميني', array['gb']),
    ('mg', array['gb']),
    ('ام جي', array['gb']),
    ('إم جي', array['gb']),
    ('lotus', array['gb']),
    ('لوتس', array['gb']),
    ('seat', array['es']),
    ('سيات', array['es']),
    ('cupra', array['es']),
    ('كوبرا', array['es']),
    ('skoda', array['cz']),
    ('škoda', array['cz']),
    ('سكودا', array['cz']),
    ('dacia', array['ro']),
    ('داسيا', array['ro']),
    ('lynk & co', array['cn','se']),
    ('lynk and co', array['cn','se']),
    ('lynk', array['cn','se']),
    ('لينك اند كو', array['cn','se']),
    ('لينك آند كو', array['cn','se'])
      ) as brand(alias, origins)
      where private.normalize_vehicle_brand(brand.alias)
          = private.normalize_vehicle_brand(p_make)
        and p_origin = any(brand.origins)
    )
  end
$$;

create function private.listings_validate_brand_origin()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not private.brand_origin_allowed(
    new.attributes ->> 'make',
    new.attributes ->> 'manufacturer_origin'
  ) then
    raise exception 'brand_origin_mismatch' using errcode = '23514',
      detail = 'The brand country of origin does not match the manufacturer.';
  end if;
  return new;
end
$$;

drop trigger if exists listings_35_brand_origin on public.listings;
create trigger listings_35_brand_origin
  before insert or update on public.listings
  for each row execute function private.listings_validate_brand_origin();

revoke all on function private.normalize_vehicle_brand(text)
  from public, anon, authenticated, service_role;
revoke all on function private.brand_origin_allowed(text, text)
  from public, anon, authenticated, service_role;
revoke all on function private.listings_validate_brand_origin()
  from public, anon, authenticated, service_role;
