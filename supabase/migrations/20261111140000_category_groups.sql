-- Grouped electronics, contracting, services, camping, and sports categories.
-- Existing category rows, listings, numbers, and view counters are not
-- rewritten. New rows are inserted only when the slug is absent. Reused
-- slugs keep their ids. A few display names are aligned with the app.
-- Not deployed.

update public.categories
set name_en = 'Electrical Services', name_ar = 'خدمات الكهرباء'
where slug = 'contracting-electrical'
  and (name_en is distinct from 'Electrical Services'
    or name_ar is distinct from 'خدمات الكهرباء');

update public.categories
set name_en = 'Building Materials', name_ar = 'مواد بناء'
where slug = 'contracting-materials'
  and (name_en is distinct from 'Building Materials'
    or name_ar is distinct from 'مواد بناء');

update public.categories
set name_en = 'Moving Services', name_ar = 'خدمات النقل'
where slug = 'services-moving'
  and (name_en is distinct from 'Moving Services'
    or name_ar is distinct from 'خدمات النقل');

update public.categories
set name_en = 'Other Services', name_ar = 'خدمات أخرى'
where slug = 'services-other'
  and (name_en is distinct from 'Other Services'
    or name_ar is distinct from 'خدمات أخرى');

insert into public.categories (slug, parent_id, name_en, name_ar, icon, sort_order)
select v.slug, parent.id, v.name_en, v.name_ar, parent.icon, v.sort_order
from (values
  ('electronics-iphone', 'electronics', 'iPhone', 'آيفون', 20),
  ('electronics-samsung', 'electronics', 'Samsung Galaxy', 'سامسونج جالكسي', 21),
  ('electronics-huawei', 'electronics', 'Huawei', 'هواوي', 22),
  ('electronics-xiaomi', 'electronics', 'Xiaomi', 'شاومي', 23),
  ('electronics-phones-other', 'electronics', 'Other Mobile Phones', 'هواتف أخرى', 24),
  ('electronics-phone-accessories', 'electronics', 'Mobile Accessories', 'إكسسوارات الهواتف', 25),
  ('electronics-tablets', 'electronics', 'Tablets', 'أجهزة لوحية', 26),
  ('electronics-laptops', 'electronics', 'Laptops', 'أجهزة لابتوب', 27),
  ('electronics-desktops', 'electronics', 'Desktop Computers', 'أجهزة مكتبية', 28),
  ('electronics-computer-accessories', 'electronics', 'Computer Accessories', 'إكسسوارات الكمبيوتر', 29),
  ('electronics-monitors', 'electronics', 'Monitors', 'شاشات', 30),
  ('electronics-security-cameras', 'electronics', 'Security Cameras', 'كاميرات مراقبة', 31),
  ('electronics-digital-cameras', 'electronics', 'Digital Cameras', 'كاميرات رقمية', 32),
  ('electronics-professional-cameras', 'electronics', 'Professional Cameras', 'كاميرات احترافية', 33),
  ('electronics-playstation', 'electronics', 'PlayStation', 'بلايستيشن', 34),
  ('electronics-xbox', 'electronics', 'Xbox', 'إكس بوكس', 35),
  ('electronics-video-games', 'electronics', 'Video Games', 'ألعاب فيديو', 36),
  ('electronics-gaming-accounts', 'electronics', 'Gaming Accounts', 'حسابات ألعاب', 37),
  ('electronics-gaming-cards', 'electronics', 'Gaming Gift Cards', 'بطاقات ألعاب', 38),
  ('electronics-appliances', 'electronics', 'Home Appliances', 'أجهزة منزلية', 39),
  ('electronics-phone-numbers', 'electronics', 'Phone Numbers', 'أرقام هواتف', 40),
  ('electronics-headphones', 'electronics', 'Headphones', 'سماعات', 41),
  ('electronics-routers', 'electronics', 'Routers', 'راوترات', 42),
  ('electronics-networking', 'electronics', 'Networking Equipment', 'معدات الشبكات', 43),
  ('electronics-navigation', 'electronics', 'Navigation Devices', 'أجهزة ملاحة', 44),
  ('electronics-printers', 'electronics', 'Printers', 'طابعات', 45),
  ('electronics-smartwatches', 'electronics', 'Smartwatches', 'ساعات ذكية', 46),
  ('electronics-televisions', 'electronics', 'Televisions', 'تلفزيونات', 47),
  ('electronics-receivers', 'electronics', 'Receivers', 'ريسيفرات', 48),
  ('electronics-wanted', 'electronics', 'Wanted Electronics', 'إلكترونيات مطلوبة', 49),
  ('electronics-services', 'electronics', 'Electronics Services', 'خدمات الإلكترونيات', 50),
  ('electronics-repair', 'electronics', 'Electronics Repair', 'صيانة الإلكترونيات', 51),
  ('electronics-other', 'electronics', 'Other Electronics', 'إلكترونيات أخرى', 52),
  ('contracting-pest-control', 'contracting', 'Pest Control', 'مكافحة الحشرات', 20),
  ('contracting-drains', 'contracting', 'Drain Cleaning', 'تسليك المجاري', 21),
  ('contracting-locksmith', 'contracting', 'Locksmith Services', 'خدمات الأقفال', 22),
  ('contracting-ac', 'contracting', 'Air Conditioning', 'تكييف', 23),
  ('contracting-painting', 'contracting', 'Painting', 'صبغ', 24),
  ('contracting-interior', 'contracting', 'Interior Decoration', 'ديكور داخلي', 25),
  ('contracting-garden-design', 'contracting', 'Garden Design', 'تصميم الحدائق', 26),
  ('contracting-landscaping', 'contracting', 'Landscaping', 'تنسيق الحدائق', 27),
  ('contracting-appliance-repair', 'contracting', 'Appliance Repair', 'تصليح الأجهزة', 28),
  ('contracting-tiles', 'contracting', 'Tiles', 'بلاط', 29),
  ('contracting-flooring', 'contracting', 'Flooring', 'أرضيات', 30),
  ('contracting-insulation', 'contracting', 'Insulation', 'عزل', 31),
  ('contracting-welding', 'contracting', 'Welding', 'لحام', 32),
  ('contracting-carpentry', 'contracting', 'Carpentry', 'نجارة', 33),
  ('contracting-aluminum', 'contracting', 'Aluminum Works', 'أعمال الألمنيوم', 34),
  ('contracting-glass', 'contracting', 'Glass Works', 'أعمال الزجاج', 35),
  ('contracting-doors', 'contracting', 'Doors', 'أبواب', 36),
  ('contracting-elevators', 'contracting', 'Elevators', 'مصاعد', 37),
  ('contracting-ventilation', 'contracting', 'Ventilation', 'تهوية', 38),
  ('contracting-water-tanks', 'contracting', 'Water Tanks', 'خزانات مياه', 39),
  ('contracting-agriculture', 'contracting', 'Agricultural Products', 'منتجات زراعية', 40),
  ('services-satellite', 'services', 'Satellite Installation', 'تركيب ستلايت', 20),
  ('services-government-paperwork', 'services', 'Government Paperwork', 'معاملات حكومية', 21),
  ('services-domestic-labor', 'services', 'Domestic Labor Services', 'خدمات العمالة المنزلية', 22),
  ('services-weddings', 'services', 'Wedding Services', 'خدمات الأفراح', 23),
  ('services-tailoring', 'services', 'Tailoring', 'خياطة', 24),
  ('services-medical', 'services', 'Medical Services', 'خدمات طبية', 25),
  ('services-travel', 'services', 'Travel Services', 'خدمات السفر', 26),
  ('services-salons', 'services', 'Salons', 'صالونات', 27),
  ('services-laundry', 'services', 'Laundry', 'مغاسل', 28),
  ('services-food', 'services', 'Food Services', 'خدمات الطعام', 29),
  ('services-business-licensing', 'services', 'Business Licensing', 'تراخيص تجارية', 30),
  ('services-advertising', 'services', 'Advertising Services', 'خدمات إعلانية', 31),
  ('services-delivery', 'services', 'Delivery Services', 'خدمات التوصيل', 32),
  ('camping-bouncy-castles', 'camping', 'Bouncy Castles', 'زحاليق هوائية', 20),
  ('camping-supplies', 'camping', 'Camping Supplies', 'مستلزمات التخييم', 21),
  ('camping-fishing', 'camping', 'Fishing Equipment', 'معدات الصيد', 22),
  ('camping-generators', 'camping', 'Generators', 'مولدات', 23),
  ('camping-trips', 'camping', 'Outdoor Trips', 'رحلات برية', 24),
  ('camping-cabins', 'camping', 'Cabins', 'كرفانات وبيوت', 25),
  ('camping-solar', 'camping', 'Solar Equipment', 'معدات الطاقة الشمسية', 26),
  ('camping-rentals', 'camping', 'Camp Rentals', 'تأجير مخيمات', 27),
  ('camping-charcoal', 'camping', 'Charcoal', 'فحم', 28),
  ('camping-firewood', 'camping', 'Firewood', 'حطب', 29),
  ('camping-satellite', 'camping', 'Desert Satellite Equipment', 'معدات ستلايت البر', 30),
  ('camping-other', 'camping', 'Other Camping Equipment', 'معدات تخييم أخرى', 31),
  ('sports-gyms', 'sports', 'Gyms', 'أندية رياضية', 20),
  ('sports-resorts', 'sports', 'Wellness Resorts', 'منتجعات استجمام', 21),
  ('sports-fields', 'sports', 'Sports Fields', 'ملاعب', 22),
  ('sports-football', 'sports', 'Football', 'كرة قدم', 23),
  ('sports-padel', 'sports', 'Padel', 'بادل', 24),
  ('sports-hunting', 'sports', 'Hunting', 'صيد', 25),
  ('sports-fishing', 'sports', 'Fishing', 'صيد أسماك', 26),
  ('sports-sportswear', 'sports', 'Sportswear', 'ملابس رياضية', 27),
  ('sports-equipment', 'sports', 'Sports Equipment', 'معدات رياضية', 28),
  ('sports-other', 'sports', 'Other Sports', 'رياضات أخرى', 29)
) as v (slug, parent_slug, name_en, name_ar, sort_order)
join public.categories parent
  on parent.slug = v.parent_slug and parent.parent_id is null
on conflict (slug) do nothing;

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options,
  min_value, max_value, is_required, is_filterable, sort_order
)
select category.id, field.key, field.label_en, field.label_ar,
       field.data_type::public.attribute_data_type, field.options::jsonb,
       field.min_value, field.max_value, false, false, field.sort_order
from public.categories category
join (values
  ('electronics-iphone', 'manufacturer', 'Manufacturer', 'الشركة المصنعة', 'text', '[]', null::numeric, null::numeric, 1),
  ('electronics-iphone', 'model', 'Model', 'الطراز', 'text', '[]', null, null, 2),
  ('electronics-iphone', 'storage', 'Storage capacity', 'سعة التخزين', 'select', '[{"value":"16gb","label_en":"16 GB","label_ar":"16 جيجا"},{"value":"32gb","label_en":"32 GB","label_ar":"32 جيجا"},{"value":"64gb","label_en":"64 GB","label_ar":"64 جيجا"},{"value":"128gb","label_en":"128 GB","label_ar":"128 جيجا"},{"value":"256gb","label_en":"256 GB","label_ar":"256 جيجا"},{"value":"512gb","label_en":"512 GB","label_ar":"512 جيجا"},{"value":"1tb","label_en":"1 TB","label_ar":"1 تيرا"},{"value":"2tb","label_en":"2 TB","label_ar":"2 تيرا"},{"value":"other","label_en":"Other","label_ar":"أخرى"}]', null, null, 3),
  ('electronics-iphone', 'ram', 'RAM', 'الذاكرة', 'select', '[{"value":"2gb","label_en":"2 GB","label_ar":"2 جيجا"},{"value":"4gb","label_en":"4 GB","label_ar":"4 جيجا"},{"value":"6gb","label_en":"6 GB","label_ar":"6 جيجا"},{"value":"8gb","label_en":"8 GB","label_ar":"8 جيجا"},{"value":"12gb","label_en":"12 GB","label_ar":"12 جيجا"},{"value":"16gb","label_en":"16 GB","label_ar":"16 جيجا"},{"value":"32gb","label_en":"32 GB","label_ar":"32 جيجا"},{"value":"64gb","label_en":"64 GB","label_ar":"64 جيجا"},{"value":"other","label_en":"Other","label_ar":"أخرى"}]', null, null, 4),
  ('electronics-iphone', 'color', 'Color', 'اللون', 'text', '[]', null, null, 5),
  ('electronics-iphone', 'battery_condition', 'Battery condition', 'حالة البطارية', 'select', '[{"value":"excellent","label_en":"Excellent","label_ar":"ممتازة"},{"value":"good","label_en":"Good","label_ar":"جيدة"},{"value":"fair","label_en":"Fair","label_ar":"متوسطة"},{"value":"weak","label_en":"Weak","label_ar":"ضعيفة"},{"value":"replaced","label_en":"Replaced","label_ar":"مستبدلة"}]', null, null, 6),
  ('electronics-iphone', 'warranty', 'Warranty', 'الضمان', 'select', '[{"value":"none","label_en":"No warranty","label_ar":"بدون ضمان"},{"value":"remaining","label_en":"Warranty remaining","label_ar":"الضمان ساري"},{"value":"expired","label_en":"Warranty expired","label_ar":"الضمان منتهٍ"}]', null, null, 7),
  ('electronics-iphone', 'accessories_included', 'Accessories included', 'الملحقات المشمولة', 'text', '[]', null, null, 8)
) as field (slug, key, label_en, label_ar, data_type, options, min_value, max_value, sort_order)
  on field.slug = category.slug
where not exists (
  select 1 from public.category_attributes existing
  where existing.category_id = category.id and existing.key = field.key
);

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options,
  min_value, max_value, is_required, is_filterable, sort_order
)
select target.id, source_attr.key, source_attr.label_en, source_attr.label_ar,
       source_attr.data_type, source_attr.options, source_attr.min_value,
       source_attr.max_value, false, false, source_attr.sort_order
from public.categories target
join public.categories source on source.slug = 'electronics-iphone'
join public.category_attributes source_attr on source_attr.category_id = source.id
where target.slug in (
  'electronics-samsung',
  'electronics-huawei',
  'electronics-xiaomi',
  'electronics-phones-other'
)
and source_attr.key in (
  'manufacturer', 'model', 'storage', 'ram', 'color',
  'battery_condition', 'warranty', 'accessories_included'
)
and not exists (
  select 1 from public.category_attributes existing
  where existing.category_id = target.id and existing.key = source_attr.key
);

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options,
  min_value, max_value, is_required, is_filterable, sort_order
)
select category.id, field.key, field.label_en, field.label_ar,
       field.data_type::public.attribute_data_type, field.options::jsonb,
       field.min_value, field.max_value, false, false, field.sort_order
from public.categories category
join (values
  ('electronics-phone-accessories', 'manufacturer', 'Manufacturer', 'الشركة المصنعة', 'text', '[]', null::numeric, null::numeric, 1),
  ('electronics-phone-accessories', 'model', 'Model', 'الطراز', 'text', '[]', null, null, 2),
  ('electronics-phone-accessories', 'color', 'Color', 'اللون', 'text', '[]', null, null, 3),
  ('electronics-phone-accessories', 'warranty', 'Warranty', 'الضمان', 'select', '[{"value":"none","label_en":"No warranty","label_ar":"بدون ضمان"},{"value":"remaining","label_en":"Warranty remaining","label_ar":"الضمان ساري"},{"value":"expired","label_en":"Warranty expired","label_ar":"الضمان منتهٍ"}]', null, null, 4),
  ('electronics-laptops', 'manufacturer', 'Manufacturer', 'الشركة المصنعة', 'text', '[]', null, null, 1),
  ('electronics-laptops', 'model', 'Model', 'الطراز', 'text', '[]', null, null, 2),
  ('electronics-laptops', 'processor', 'Processor', 'المعالج', 'text', '[]', null, null, 3),
  ('electronics-laptops', 'ram', 'RAM', 'الذاكرة', 'select', '[{"value":"2gb","label_en":"2 GB","label_ar":"2 جيجا"},{"value":"4gb","label_en":"4 GB","label_ar":"4 جيجا"},{"value":"6gb","label_en":"6 GB","label_ar":"6 جيجا"},{"value":"8gb","label_en":"8 GB","label_ar":"8 جيجا"},{"value":"12gb","label_en":"12 GB","label_ar":"12 جيجا"},{"value":"16gb","label_en":"16 GB","label_ar":"16 جيجا"},{"value":"32gb","label_en":"32 GB","label_ar":"32 جيجا"},{"value":"64gb","label_en":"64 GB","label_ar":"64 جيجا"},{"value":"other","label_en":"Other","label_ar":"أخرى"}]', null, null, 4),
  ('electronics-laptops', 'storage', 'Storage capacity', 'سعة التخزين', 'select', '[{"value":"16gb","label_en":"16 GB","label_ar":"16 جيجا"},{"value":"32gb","label_en":"32 GB","label_ar":"32 جيجا"},{"value":"64gb","label_en":"64 GB","label_ar":"64 جيجا"},{"value":"128gb","label_en":"128 GB","label_ar":"128 جيجا"},{"value":"256gb","label_en":"256 GB","label_ar":"256 جيجا"},{"value":"512gb","label_en":"512 GB","label_ar":"512 جيجا"},{"value":"1tb","label_en":"1 TB","label_ar":"1 تيرا"},{"value":"2tb","label_en":"2 TB","label_ar":"2 تيرا"},{"value":"other","label_en":"Other","label_ar":"أخرى"}]', null, null, 5),
  ('electronics-laptops', 'graphics', 'Graphics', 'كرت الشاشة', 'text', '[]', null, null, 6),
  ('electronics-laptops', 'screen_size', 'Screen size', 'مقاس الشاشة', 'text', '[]', null, null, 7),
  ('electronics-laptops', 'warranty', 'Warranty', 'الضمان', 'select', '[{"value":"none","label_en":"No warranty","label_ar":"بدون ضمان"},{"value":"remaining","label_en":"Warranty remaining","label_ar":"الضمان ساري"},{"value":"expired","label_en":"Warranty expired","label_ar":"الضمان منتهٍ"}]', null, null, 8),
  ('electronics-desktops', 'manufacturer', 'Manufacturer', 'الشركة المصنعة', 'text', '[]', null, null, 1),
  ('electronics-desktops', 'model', 'Model', 'الطراز', 'text', '[]', null, null, 2),
  ('electronics-desktops', 'processor', 'Processor', 'المعالج', 'text', '[]', null, null, 3),
  ('electronics-desktops', 'ram', 'RAM', 'الذاكرة', 'select', '[{"value":"2gb","label_en":"2 GB","label_ar":"2 جيجا"},{"value":"4gb","label_en":"4 GB","label_ar":"4 جيجا"},{"value":"6gb","label_en":"6 GB","label_ar":"6 جيجا"},{"value":"8gb","label_en":"8 GB","label_ar":"8 جيجا"},{"value":"12gb","label_en":"12 GB","label_ar":"12 جيجا"},{"value":"16gb","label_en":"16 GB","label_ar":"16 جيجا"},{"value":"32gb","label_en":"32 GB","label_ar":"32 جيجا"},{"value":"64gb","label_en":"64 GB","label_ar":"64 جيجا"},{"value":"other","label_en":"Other","label_ar":"أخرى"}]', null, null, 4),
  ('electronics-desktops', 'storage', 'Storage capacity', 'سعة التخزين', 'select', '[{"value":"16gb","label_en":"16 GB","label_ar":"16 جيجا"},{"value":"32gb","label_en":"32 GB","label_ar":"32 جيجا"},{"value":"64gb","label_en":"64 GB","label_ar":"64 جيجا"},{"value":"128gb","label_en":"128 GB","label_ar":"128 جيجا"},{"value":"256gb","label_en":"256 GB","label_ar":"256 جيجا"},{"value":"512gb","label_en":"512 GB","label_ar":"512 جيجا"},{"value":"1tb","label_en":"1 TB","label_ar":"1 تيرا"},{"value":"2tb","label_en":"2 TB","label_ar":"2 تيرا"},{"value":"other","label_en":"Other","label_ar":"أخرى"}]', null, null, 5),
  ('electronics-desktops', 'graphics', 'Graphics', 'كرت الشاشة', 'text', '[]', null, null, 6),
  ('electronics-desktops', 'warranty', 'Warranty', 'الضمان', 'select', '[{"value":"none","label_en":"No warranty","label_ar":"بدون ضمان"},{"value":"remaining","label_en":"Warranty remaining","label_ar":"الضمان ساري"},{"value":"expired","label_en":"Warranty expired","label_ar":"الضمان منتهٍ"}]', null, null, 7),
  ('electronics-computer-accessories', 'manufacturer', 'Manufacturer', 'الشركة المصنعة', 'text', '[]', null, null, 1),
  ('electronics-computer-accessories', 'model', 'Model', 'الطراز', 'text', '[]', null, null, 2),
  ('electronics-computer-accessories', 'warranty', 'Warranty', 'الضمان', 'select', '[{"value":"none","label_en":"No warranty","label_ar":"بدون ضمان"},{"value":"remaining","label_en":"Warranty remaining","label_ar":"الضمان ساري"},{"value":"expired","label_en":"Warranty expired","label_ar":"الضمان منتهٍ"}]', null, null, 3),
  ('electronics-monitors', 'manufacturer', 'Manufacturer', 'الشركة المصنعة', 'text', '[]', null, null, 1),
  ('electronics-monitors', 'model', 'Model', 'الطراز', 'text', '[]', null, null, 2),
  ('electronics-monitors', 'screen_size', 'Screen size', 'مقاس الشاشة', 'text', '[]', null, null, 3),
  ('electronics-monitors', 'screen_resolution', 'Screen resolution', 'دقة الشاشة', 'text', '[]', null, null, 4),
  ('electronics-security-cameras', 'manufacturer', 'Manufacturer', 'الشركة المصنعة', 'text', '[]', null, null, 1),
  ('electronics-security-cameras', 'model', 'Model', 'الطراز', 'text', '[]', null, null, 2),
  ('electronics-security-cameras', 'screen_resolution', 'Screen resolution', 'دقة الشاشة', 'text', '[]', null, null, 3),
  ('electronics-security-cameras', 'camera_type', 'Camera type', 'نوع الكاميرا', 'text', '[]', null, null, 4),
  ('electronics-security-cameras', 'connectivity', 'Connectivity', 'الاتصال', 'select', '[{"value":"wifi","label_en":"Wi-Fi","label_ar":"واي فاي"},{"value":"bluetooth","label_en":"Bluetooth","label_ar":"بلوتوث"},{"value":"cellular","label_en":"Cellular","label_ar":"شبكة الجوال"},{"value":"wired","label_en":"Wired","label_ar":"سلكي"},{"value":"other","label_en":"Other","label_ar":"أخرى"}]', null, null, 5),
  ('electronics-digital-cameras', 'manufacturer', 'Manufacturer', 'الشركة المصنعة', 'text', '[]', null, null, 1),
  ('electronics-digital-cameras', 'model', 'Model', 'الطراز', 'text', '[]', null, null, 2),
  ('electronics-digital-cameras', 'screen_resolution', 'Screen resolution', 'دقة الشاشة', 'text', '[]', null, null, 3),
  ('electronics-digital-cameras', 'lens_compatibility', 'Lens compatibility', 'توافق العدسات', 'text', '[]', null, null, 4),
  ('electronics-digital-cameras', 'camera_type', 'Camera type', 'نوع الكاميرا', 'text', '[]', null, null, 5),
  ('electronics-playstation', 'platform', 'Platform', 'المنصة', 'select', '[{"value":"playstation","label_en":"PlayStation","label_ar":"بلايستيشن"},{"value":"xbox","label_en":"Xbox","label_ar":"إكس بوكس"},{"value":"pc","label_en":"PC","label_ar":"كمبيوتر"},{"value":"nintendo","label_en":"Nintendo","label_ar":"نينتندو"},{"value":"mobile","label_en":"Mobile","label_ar":"جوال"},{"value":"other","label_en":"Other","label_ar":"أخرى"}]', null, null, 1),
  ('electronics-playstation', 'edition', 'Edition', 'الإصدار', 'text', '[]', null, null, 2),
  ('electronics-playstation', 'storage', 'Storage capacity', 'سعة التخزين', 'select', '[{"value":"16gb","label_en":"16 GB","label_ar":"16 جيجا"},{"value":"32gb","label_en":"32 GB","label_ar":"32 جيجا"},{"value":"64gb","label_en":"64 GB","label_ar":"64 جيجا"},{"value":"128gb","label_en":"128 GB","label_ar":"128 جيجا"},{"value":"256gb","label_en":"256 GB","label_ar":"256 جيجا"},{"value":"512gb","label_en":"512 GB","label_ar":"512 جيجا"},{"value":"1tb","label_en":"1 TB","label_ar":"1 تيرا"},{"value":"2tb","label_en":"2 TB","label_ar":"2 تيرا"},{"value":"other","label_en":"Other","label_ar":"أخرى"}]', null, null, 3),
  ('electronics-playstation', 'warranty', 'Warranty', 'الضمان', 'select', '[{"value":"none","label_en":"No warranty","label_ar":"بدون ضمان"},{"value":"remaining","label_en":"Warranty remaining","label_ar":"الضمان ساري"},{"value":"expired","label_en":"Warranty expired","label_ar":"الضمان منتهٍ"}]', null, null, 4),
  ('electronics-video-games', 'platform', 'Platform', 'المنصة', 'select', '[{"value":"playstation","label_en":"PlayStation","label_ar":"بلايستيشن"},{"value":"xbox","label_en":"Xbox","label_ar":"إكس بوكس"},{"value":"pc","label_en":"PC","label_ar":"كمبيوتر"},{"value":"nintendo","label_en":"Nintendo","label_ar":"نينتندو"},{"value":"mobile","label_en":"Mobile","label_ar":"جوال"},{"value":"other","label_en":"Other","label_ar":"أخرى"}]', null, null, 1),
  ('electronics-video-games', 'edition', 'Edition', 'الإصدار', 'text', '[]', null, null, 2),
  ('electronics-gaming-accounts', 'platform', 'Platform', 'المنصة', 'select', '[{"value":"playstation","label_en":"PlayStation","label_ar":"بلايستيشن"},{"value":"xbox","label_en":"Xbox","label_ar":"إكس بوكس"},{"value":"pc","label_en":"PC","label_ar":"كمبيوتر"},{"value":"nintendo","label_en":"Nintendo","label_ar":"نينتندو"},{"value":"mobile","label_en":"Mobile","label_ar":"جوال"},{"value":"other","label_en":"Other","label_ar":"أخرى"}]', null, null, 1),
  ('electronics-appliances', 'manufacturer', 'Manufacturer', 'الشركة المصنعة', 'text', '[]', null, null, 1),
  ('electronics-appliances', 'model', 'Model', 'الطراز', 'text', '[]', null, null, 2),
  ('electronics-appliances', 'capacity', 'Capacity', 'السعة', 'text', '[]', null, null, 3),
  ('electronics-appliances', 'dimensions', 'Dimensions', 'الأبعاد', 'text', '[]', null, null, 4),
  ('electronics-headphones', 'manufacturer', 'Manufacturer', 'الشركة المصنعة', 'text', '[]', null, null, 1),
  ('electronics-headphones', 'model', 'Model', 'الطراز', 'text', '[]', null, null, 2),
  ('electronics-headphones', 'color', 'Color', 'اللون', 'text', '[]', null, null, 3),
  ('electronics-headphones', 'connectivity', 'Connectivity', 'الاتصال', 'select', '[{"value":"wifi","label_en":"Wi-Fi","label_ar":"واي فاي"},{"value":"bluetooth","label_en":"Bluetooth","label_ar":"بلوتوث"},{"value":"cellular","label_en":"Cellular","label_ar":"شبكة الجوال"},{"value":"wired","label_en":"Wired","label_ar":"سلكي"},{"value":"other","label_en":"Other","label_ar":"أخرى"}]', null, null, 4),
  ('electronics-routers', 'manufacturer', 'Manufacturer', 'الشركة المصنعة', 'text', '[]', null, null, 1),
  ('electronics-routers', 'model', 'Model', 'الطراز', 'text', '[]', null, null, 2),
  ('electronics-routers', 'connectivity', 'Connectivity', 'الاتصال', 'select', '[{"value":"wifi","label_en":"Wi-Fi","label_ar":"واي فاي"},{"value":"bluetooth","label_en":"Bluetooth","label_ar":"بلوتوث"},{"value":"cellular","label_en":"Cellular","label_ar":"شبكة الجوال"},{"value":"wired","label_en":"Wired","label_ar":"سلكي"},{"value":"other","label_en":"Other","label_ar":"أخرى"}]', null, null, 3),
  ('electronics-televisions', 'manufacturer', 'Manufacturer', 'الشركة المصنعة', 'text', '[]', null, null, 1),
  ('electronics-televisions', 'model', 'Model', 'الطراز', 'text', '[]', null, null, 2),
  ('electronics-televisions', 'screen_size', 'Screen size', 'مقاس الشاشة', 'text', '[]', null, null, 3),
  ('electronics-televisions', 'screen_resolution', 'Screen resolution', 'دقة الشاشة', 'text', '[]', null, null, 4),
  ('electronics-services', 'service_area', 'Service area', 'نطاق الخدمة', 'text', '[]', null, null, 1),
  ('electronics-services', 'pricing_method', 'Pricing method', 'طريقة التسعير', 'select', '[{"value":"fixed","label_en":"Fixed price","label_ar":"سعر ثابت"},{"value":"quotation","label_en":"Quotation","label_ar":"حسب المعاينة"}]', null, null, 2),
  ('electronics-services', 'availability', 'Availability', 'التوفر', 'text', '[]', null, null, 3),
  ('contracting-plumbing', 'service_area', 'Service area', 'نطاق الخدمة', 'text', '[]', null, null, 1),
  ('contracting-plumbing', 'pricing_method', 'Pricing method', 'طريقة التسعير', 'select', '[{"value":"fixed","label_en":"Fixed price","label_ar":"سعر ثابت"},{"value":"quotation","label_en":"Quotation","label_ar":"حسب المعاينة"}]', null, null, 2),
  ('contracting-plumbing', 'availability', 'Availability', 'التوفر', 'text', '[]', null, null, 3),
  ('contracting-plumbing', 'experience_years', 'Experience', 'سنوات الخبرة', 'integer', '[]', 0, 80, 4),
  ('contracting-plumbing', 'materials_supplied', 'Materials supplied', 'المواد مشمولة', 'boolean', '[]', null, null, 5),
  ('services-cleaning', 'service_location', 'Service location', 'موقع الخدمة', 'text', '[]', null, null, 1),
  ('services-cleaning', 'pricing_method', 'Pricing method', 'طريقة التسعير', 'select', '[{"value":"fixed","label_en":"Fixed price","label_ar":"سعر ثابت"},{"value":"quotation","label_en":"Quotation","label_ar":"حسب المعاينة"}]', null, null, 2),
  ('services-cleaning', 'availability', 'Availability', 'التوفر', 'text', '[]', null, null, 3),
  ('services-cleaning', 'service_duration', 'Service duration', 'مدة الخدمة', 'text', '[]', null, null, 4),
  ('services-cleaning', 'appointment_availability', 'Appointment availability', 'مواعيد الحجز', 'text', '[]', null, null, 5),
  ('camping-tents', 'offer_type', 'Sale or rental', 'بيع أو إيجار', 'select', '[{"value":"sale","label_en":"For sale","label_ar":"للبيع"},{"value":"rent","label_en":"For rent","label_ar":"للإيجار"}]', null, null, 1),
  ('camping-tents', 'capacity', 'Capacity', 'السعة', 'text', '[]', null, null, 2),
  ('camping-tents', 'size', 'Size', 'المقاس', 'text', '[]', null, null, 3),
  ('camping-tents', 'rental_duration', 'Rental duration', 'مدة الإيجار', 'text', '[]', null, null, 4),
  ('camping-tents', 'equipment_included', 'Equipment included', 'المعدات المشمولة', 'text', '[]', null, null, 5),
  ('camping-tents', 'availability', 'Availability', 'التوفر', 'text', '[]', null, null, 6),
  ('camping-generators', 'offer_type', 'Sale or rental', 'بيع أو إيجار', 'select', '[{"value":"sale","label_en":"For sale","label_ar":"للبيع"},{"value":"rent","label_en":"For rent","label_ar":"للإيجار"}]', null, null, 1),
  ('camping-generators', 'power_rating', 'Power rating', 'قدرة التشغيل', 'text', '[]', null, null, 2),
  ('camping-generators', 'equipment_included', 'Equipment included', 'المعدات المشمولة', 'text', '[]', null, null, 3),
  ('camping-generators', 'availability', 'Availability', 'التوفر', 'text', '[]', null, null, 4),
  ('camping-fishing', 'offer_type', 'Sale or rental', 'بيع أو إيجار', 'select', '[{"value":"sale","label_en":"For sale","label_ar":"للبيع"},{"value":"rent","label_en":"For rent","label_ar":"للإيجار"}]', null, null, 1),
  ('camping-fishing', 'equipment_included', 'Equipment included', 'المعدات المشمولة', 'text', '[]', null, null, 2),
  ('camping-fishing', 'availability', 'Availability', 'التوفر', 'text', '[]', null, null, 3),
  ('camping-charcoal', 'offer_type', 'Sale or rental', 'بيع أو إيجار', 'select', '[{"value":"sale","label_en":"For sale","label_ar":"للبيع"},{"value":"rent","label_en":"For rent","label_ar":"للإيجار"}]', null, null, 1),
  ('camping-charcoal', 'size', 'Size', 'المقاس', 'text', '[]', null, null, 2),
  ('camping-charcoal', 'availability', 'Availability', 'التوفر', 'text', '[]', null, null, 3),
  ('sports-gyms', 'membership_type', 'Membership or rental type', 'نوع الاشتراك أو التأجير', 'select', '[{"value":"membership","label_en":"Membership","label_ar":"اشتراك"},{"value":"day-pass","label_en":"Day pass","label_ar":"دخول يومي"},{"value":"session","label_en":"Session","label_ar":"حصة"},{"value":"rental","label_en":"Rental","label_ar":"تأجير"},{"value":"other","label_en":"Other","label_ar":"أخرى"}]', null, null, 1),
  ('sports-gyms', 'session_duration', 'Session duration', 'مدة الحصة', 'text', '[]', null, null, 2),
  ('sports-gyms', 'location_details', 'Location', 'الموقع', 'text', '[]', null, null, 3),
  ('sports-gyms', 'availability', 'Availability', 'التوفر', 'text', '[]', null, null, 4),
  ('sports-bicycles', 'manufacturer', 'Manufacturer', 'الشركة المصنعة', 'text', '[]', null, null, 1),
  ('sports-bicycles', 'equipment_type', 'Equipment type', 'نوع المعدة', 'text', '[]', null, null, 2),
  ('sports-bicycles', 'size', 'Size', 'المقاس', 'text', '[]', null, null, 3)
) as field (slug, key, label_en, label_ar, data_type, options, min_value, max_value, sort_order)
  on field.slug = category.slug
where not exists (
  select 1 from public.category_attributes existing
  where existing.category_id = category.id and existing.key = field.key
);

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options,
  min_value, max_value, is_required, is_filterable, sort_order
)
select target.id, source_attr.key, source_attr.label_en, source_attr.label_ar,
       source_attr.data_type, source_attr.options, source_attr.min_value,
       source_attr.max_value, false, false, source_attr.sort_order
from (values
  ('electronics-tablets', 'electronics-laptops'),
  ('electronics-professional-cameras', 'electronics-digital-cameras'),
  ('electronics-xbox', 'electronics-playstation'),
  ('electronics-gaming-cards', 'electronics-video-games'),
  ('electronics-smartwatches', 'electronics-headphones'),
  ('electronics-networking', 'electronics-routers'),
  ('electronics-navigation', 'electronics-routers'),
  ('electronics-printers', 'electronics-routers'),
  ('electronics-receivers', 'electronics-routers'),
  ('electronics-other', 'electronics-routers'),
  ('electronics-repair', 'electronics-services'),
  ('contracting-pest-control', 'contracting-plumbing'),
  ('contracting-drains', 'contracting-plumbing'),
  ('contracting-locksmith', 'contracting-plumbing'),
  ('contracting-ac', 'contracting-plumbing'),
  ('contracting-painting', 'contracting-plumbing'),
  ('contracting-interior', 'contracting-plumbing'),
  ('contracting-garden-design', 'contracting-plumbing'),
  ('contracting-landscaping', 'contracting-plumbing'),
  ('contracting-appliance-repair', 'contracting-plumbing'),
  ('contracting-electrical', 'contracting-plumbing'),
  ('contracting-tiles', 'contracting-plumbing'),
  ('contracting-flooring', 'contracting-plumbing'),
  ('contracting-insulation', 'contracting-plumbing'),
  ('contracting-welding', 'contracting-plumbing'),
  ('contracting-carpentry', 'contracting-plumbing'),
  ('contracting-aluminum', 'contracting-plumbing'),
  ('contracting-glass', 'contracting-plumbing'),
  ('contracting-construction', 'contracting-plumbing'),
  ('contracting-doors', 'contracting-plumbing'),
  ('contracting-elevators', 'contracting-plumbing'),
  ('contracting-ventilation', 'contracting-plumbing'),
  ('contracting-water-tanks', 'contracting-plumbing'),
  ('contracting-agriculture', 'contracting-plumbing'),
  ('contracting-materials', 'contracting-plumbing'),
  ('services-satellite', 'services-cleaning'),
  ('services-moving', 'services-cleaning'),
  ('services-government-paperwork', 'services-cleaning'),
  ('services-domestic-labor', 'services-cleaning'),
  ('services-weddings', 'services-cleaning'),
  ('services-tailoring', 'services-cleaning'),
  ('services-medical', 'services-cleaning'),
  ('services-travel', 'services-cleaning'),
  ('services-salons', 'services-cleaning'),
  ('services-laundry', 'services-cleaning'),
  ('services-food', 'services-cleaning'),
  ('services-business-licensing', 'services-cleaning'),
  ('services-advertising', 'services-cleaning'),
  ('services-delivery', 'services-cleaning'),
  ('services-other', 'services-cleaning'),
  ('camping-bouncy-castles', 'camping-tents'),
  ('camping-trips', 'camping-tents'),
  ('camping-cabins', 'camping-tents'),
  ('camping-rentals', 'camping-tents'),
  ('camping-solar', 'camping-generators'),
  ('camping-satellite', 'camping-generators'),
  ('camping-supplies', 'camping-charcoal'),
  ('camping-firewood', 'camping-charcoal'),
  ('camping-other', 'camping-charcoal'),
  ('sports-resorts', 'sports-gyms'),
  ('sports-fields', 'sports-gyms'),
  ('sports-football', 'sports-bicycles'),
  ('sports-padel', 'sports-bicycles'),
  ('sports-hunting', 'sports-bicycles'),
  ('sports-fishing', 'sports-bicycles'),
  ('sports-sportswear', 'sports-bicycles'),
  ('sports-equipment', 'sports-bicycles'),
  ('sports-other', 'sports-bicycles')
) as pair (target_slug, source_slug)
join public.categories target on target.slug = pair.target_slug
join public.categories source on source.slug = pair.source_slug
join public.category_attributes source_attr on source_attr.category_id = source.id
where source_attr.key = any (
  case pair.source_slug
    when 'electronics-laptops' then array[
      'manufacturer', 'model', 'processor', 'ram', 'storage',
      'graphics', 'screen_size', 'warranty']
    when 'electronics-digital-cameras' then array[
      'manufacturer', 'model', 'screen_resolution',
      'lens_compatibility', 'camera_type']
    when 'electronics-playstation' then array[
      'platform', 'edition', 'storage', 'warranty']
    when 'electronics-video-games' then array['platform', 'edition']
    when 'electronics-headphones' then array[
      'manufacturer', 'model', 'color', 'connectivity']
    when 'electronics-routers' then array[
      'manufacturer', 'model', 'connectivity']
    when 'electronics-services' then array[
      'service_area', 'pricing_method', 'availability']
    when 'contracting-plumbing' then array[
      'service_area', 'pricing_method', 'availability',
      'experience_years', 'materials_supplied']
    when 'services-cleaning' then array[
      'service_location', 'pricing_method', 'availability',
      'service_duration', 'appointment_availability']
    when 'camping-tents' then array[
      'offer_type', 'capacity', 'size', 'rental_duration',
      'equipment_included', 'availability']
    when 'camping-generators' then array[
      'offer_type', 'power_rating', 'equipment_included', 'availability']
    when 'camping-charcoal' then array['offer_type', 'size', 'availability']
    when 'sports-gyms' then array[
      'membership_type', 'session_duration', 'location_details', 'availability']
    when 'sports-bicycles' then array[
      'manufacturer', 'equipment_type', 'size']
  end
)
and not exists (
  select 1 from public.category_attributes existing
  where existing.category_id = target.id and existing.key = source_attr.key
);
