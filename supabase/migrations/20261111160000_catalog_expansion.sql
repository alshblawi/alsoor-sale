-- Animals, fashion, gifts, furniture, education, miscellaneous, and the two job forms.
-- Existing category ids, listing rows, and older attributes are not rewritten.
-- New rows are inserted only when the slug or attribute key is absent.
-- Not deployed.

update public.categories
set name_en = 'Living Rooms', name_ar = 'غرف المعيشة'
where slug = 'furniture-living'
  and (name_en is distinct from 'Living Rooms'
    or name_ar is distinct from 'غرف المعيشة');

update public.categories
set name_en = 'Bedrooms', name_ar = 'غرف النوم'
where slug = 'furniture-bedroom'
  and (name_en is distinct from 'Bedrooms'
    or name_ar is distinct from 'غرف النوم');

update public.categories
set name_en = 'Office Furniture', name_ar = 'أثاث مكتبي'
where slug = 'furniture-office'
  and (name_en is distinct from 'Office Furniture'
    or name_ar is distinct from 'أثاث مكتبي');

update public.categories
set name_en = 'Educational Supplies', name_ar = 'مستلزمات تعليمية'
where slug = 'education-supplies'
  and (name_en is distinct from 'Educational Supplies'
    or name_ar is distinct from 'مستلزمات تعليمية');

update public.categories
set name_en = 'Other Miscellaneous', name_ar = 'متفرقات أخرى'
where slug = 'miscellaneous-other'
  and (name_en is distinct from 'Other Miscellaneous'
    or name_ar is distinct from 'متفرقات أخرى');

insert into public.categories (slug, parent_id, name_en, name_ar, icon, sort_order)
select v.slug, parent.id, v.name_en, v.name_ar, parent.icon, v.sort_order
from (values
  ('animals-dogs', 'animals', 'Dogs', 'كلاب', 40),
  ('animals-cats', 'animals', 'Cats', 'قطط', 41),
  ('animals-birds', 'animals', 'Birds', 'طيور', 42),
  ('animals-horses', 'animals', 'Horses', 'خيول', 43),
  ('animals-livestock', 'animals', 'Livestock', 'مواشٍ', 44),
  ('animals-camels', 'animals', 'Camels', 'إبل', 45),
  ('animals-other', 'animals', 'Other Animals', 'حيوانات أخرى', 46),
  ('animals-equipment', 'animals', 'Animal Equipment', 'معدات الحيوانات', 47),
  ('animals-feed', 'animals', 'Animal Feed', 'أعلاف', 48),
  ('animals-dog-services', 'animals', 'Dog Services', 'خدمات الكلاب', 49),
  ('animals-horse-services', 'animals', 'Horse Services', 'خدمات الخيول', 50),
  ('animals-livestock-services', 'animals', 'Livestock Services', 'خدمات المواشي', 51),
  ('fashion-dishdasha', 'fashion-family', 'Dishdasha', 'دشداشة', 52),
  ('fashion-ghutra', 'fashion-family', 'Ghutra', 'غترة', 53),
  ('fashion-agal', 'fashion-family', 'Agal', 'عقال', 54),
  ('fashion-gahfiya', 'fashion-family', 'Gahfiya', 'قحفية', 55),
  ('fashion-bisht', 'fashion-family', 'Bisht', 'بشت', 56),
  ('fashion-shirts', 'fashion-family', 'Shirts', 'قمصان', 57),
  ('fashion-tshirts', 'fashion-family', 'T-Shirts', 'تيشيرتات', 58),
  ('fashion-pants', 'fashion-family', 'Pants', 'بناطيل', 59),
  ('fashion-jackets', 'fashion-family', 'Jackets', 'جاكيتات', 60),
  ('fashion-socks', 'fashion-family', 'Socks', 'جوارب', 61),
  ('fashion-hoodies', 'fashion-family', 'Hoodies', 'هوديز', 62),
  ('fashion-pullovers', 'fashion-family', 'Pullovers', 'بلوفرات', 63),
  ('fashion-sweatshirts', 'fashion-family', 'Sweatshirts', 'سويت شيرت', 64),
  ('fashion-mens-shoes', 'fashion-family', 'Men''s Shoes', 'أحذية رجالية', 65),
  ('fashion-mens-accessories', 'fashion-family', 'Men''s Accessories', 'إكسسوارات رجالية', 66),
  ('fashion-personal-care', 'fashion-family', 'Personal Care', 'عناية شخصية', 67),
  ('fashion-womens-clothing', 'fashion-family', 'Women''s Clothing', 'ملابس نسائية', 68),
  ('fashion-womens-shoes', 'fashion-family', 'Women''s Shoes', 'أحذية نسائية', 69),
  ('fashion-womens-bags', 'fashion-family', 'Women''s Bags', 'حقائب نسائية', 70),
  ('fashion-cosmetics', 'fashion-family', 'Cosmetics', 'مستحضرات تجميل', 71),
  ('fashion-womens-accessories', 'fashion-family', 'Women''s Accessories', 'إكسسوارات نسائية', 72),
  ('fashion-childrens-clothing', 'fashion-family', 'Children''s Clothing', 'ملابس أطفال', 73),
  ('fashion-childrens-shoes', 'fashion-family', 'Children''s Shoes', 'أحذية أطفال', 74),
  ('fashion-toys', 'fashion-family', 'Toys', 'ألعاب', 75),
  ('fashion-baby-supplies', 'fashion-family', 'Baby Supplies', 'مستلزمات الأطفال', 76),
  ('fashion-family-supplies', 'fashion-family', 'Family Supplies', 'مستلزمات الأسرة', 77),
  ('fashion-family-other', 'fashion-family', 'Other Family Products', 'منتجات أسرية أخرى', 78),
  ('gifts-flowers', 'gifts', 'Flowers', 'ورود', 79),
  ('gifts-prayer-beads', 'gifts', 'Prayer Beads', 'سبح', 80),
  ('gifts-rings', 'gifts', 'Rings', 'خواتم', 81),
  ('gifts-gemstones', 'gifts', 'Gemstones', 'أحجار كريمة', 82),
  ('gifts-wallets', 'gifts', 'Wallets', 'محافظ', 83),
  ('gifts-watches', 'gifts', 'Watches', 'ساعات', 84),
  ('gifts-pens', 'gifts', 'Pens', 'أقلام', 85),
  ('gifts-perfumes', 'gifts', 'Perfumes', 'عطور', 86),
  ('gifts-glasses', 'gifts', 'Glasses', 'نظارات', 87),
  ('gifts-bags', 'gifts', 'Bags', 'حقائب', 88),
  ('gifts-art', 'gifts', 'Art', 'أعمال فنية', 89),
  ('gifts-collectibles', 'gifts', 'Collectibles', 'مقتنيات', 90),
  ('gifts-incense', 'gifts', 'Incense', 'بخور', 91),
  ('gifts-other', 'gifts', 'Other Gifts', 'هدايا أخرى', 92),
  ('furniture-bedroom', 'furniture', 'Bedrooms', 'غرف النوم', 93),
  ('furniture-living', 'furniture', 'Living Rooms', 'غرف المعيشة', 94),
  ('furniture-tables', 'furniture', 'Tables', 'طاولات', 95),
  ('furniture-diwaniya', 'furniture', 'Diwaniya Furniture', 'أثاث ديوانية', 96),
  ('furniture-kitchens', 'furniture', 'Kitchens', 'مطابخ', 97),
  ('furniture-decoration', 'furniture', 'Home Decoration', 'ديكور منزلي', 98),
  ('furniture-housewares', 'furniture', 'Housewares', 'أدوات منزلية', 99),
  ('furniture-office', 'furniture', 'Office Furniture', 'أثاث مكتبي', 100),
  ('furniture-curtains', 'furniture', 'Curtains', 'ستائر', 101),
  ('furniture-rugs', 'furniture', 'Rugs', 'سجاد', 102),
  ('furniture-carpets', 'furniture', 'Carpets', 'موكيت', 103),
  ('furniture-medical-bedding', 'furniture', 'Medical Bedding', 'فرش طبي', 104),
  ('furniture-bedcovers', 'furniture', 'Bedcovers', 'أغطية أسرة', 105),
  ('furniture-other', 'furniture', 'Other Furnishings', 'مفروشات أخرى', 106),
  ('furniture-buying', 'furniture', 'Used Furniture Buying', 'شراء أثاث مستعمل', 107),
  ('furniture-upholstery', 'furniture', 'Upholstery', 'تنجيد', 108),
  ('education-supplies', 'education', 'Educational Supplies', 'مستلزمات تعليمية', 109),
  ('education-arabic', 'education', 'Arabic Language', 'لغة عربية', 110),
  ('education-english', 'education', 'English Language', 'لغة إنجليزية', 111),
  ('education-french', 'education', 'French Language', 'لغة فرنسية', 112),
  ('education-biology', 'education', 'Biology', 'أحياء', 113),
  ('education-chemistry', 'education', 'Chemistry', 'كيمياء', 114),
  ('education-physics', 'education', 'Physics', 'فيزياء', 115),
  ('education-mathematics', 'education', 'Mathematics Tutoring', 'تدريس رياضيات', 116),
  ('education-other-subjects', 'education', 'Other School Subjects', 'مواد مدرسية أخرى', 117),
  ('education-university', 'education', 'University Education', 'تعليم جامعي', 118),
  ('education-services', 'education', 'Educational Services', 'خدمات تعليمية', 119),
  ('miscellaneous-coins', 'miscellaneous', 'Coins', 'عملات', 120),
  ('miscellaneous-stamps', 'miscellaneous', 'Stamps', 'طوابع', 121),
  ('miscellaneous-instruments', 'miscellaneous', 'Musical Instruments', 'آلات موسيقية', 122),
  ('miscellaneous-books', 'miscellaneous', 'Books', 'كتب', 123),
  ('miscellaneous-wholesale', 'miscellaneous', 'Wholesale Products', 'منتجات جملة', 124),
  ('miscellaneous-other', 'miscellaneous', 'Other Miscellaneous', 'متفرقات أخرى', 125),
  ('miscellaneous-printing', 'miscellaneous', 'Printing Services', 'خدمات طباعة', 126),
  ('miscellaneous-lost-found', 'miscellaneous', 'Lost and Found', 'مفقودات', 127),
  ('jobs-vacancies', 'jobs', 'Job Vacancies', 'وظائف شاغرة', 128),
  ('jobs-seekers', 'jobs', 'Job Seekers', 'باحث عن عمل', 129)
) as v(slug, parent_slug, name_en, name_ar, sort_order)
join public.categories parent on parent.slug = v.parent_slug
where not exists (select 1 from public.categories existing where existing.slug = v.slug);

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select category.id, v.key, v.label_en, v.label_ar, v.data_type::public.attribute_data_type,
       v.options, v.min_value::numeric, v.max_value::numeric, v.is_required, v.is_filterable, v.sort_order
from public.categories category
cross join (values
    ('species', 'Species', 'النوع', 'text', '[]'::jsonb, null, null, false, false, 1),
    ('breed', 'Breed', 'السلالة', 'text', '[]'::jsonb, null, null, false, false, 2),
    ('age', 'Age', 'العمر', 'text', '[]'::jsonb, null, null, false, false, 3),
    ('sex', 'Sex', 'الجنس', 'select', '[{"value": "male", "label_en": "Male", "label_ar": "ذكر"}, {"value": "female", "label_en": "Female", "label_ar": "أنثى"}, {"value": "unknown", "label_en": "Unknown", "label_ar": "غير محدد"}]'::jsonb, null, null, false, false, 4),
    ('quantity', 'Quantity', 'العدد', 'integer', '[]'::jsonb, 1, 10000, false, false, 5),
    ('color', 'Color', 'اللون', 'text', '[]'::jsonb, null, null, false, false, 6),
    ('health_description', 'Health description', 'وصف الحالة الصحية', 'text', '[]'::jsonb, null, null, false, false, 7),
    ('vaccination_details', 'Vaccination details', 'تفاصيل التطعيم', 'text', '[]'::jsonb, null, null, false, false, 8),
    ('pedigree_details', 'Pedigree details', 'تفاصيل النسب', 'text', '[]'::jsonb, null, null, false, false, 9)
) as v(key, label_en, label_ar, data_type, options, min_value, max_value, is_required, is_filterable, sort_order)
where category.slug = 'animals-dogs'
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = category.id and existing.key = v.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select target.id, source.key, source.label_en, source.label_ar, source.data_type,
       source.options, source.min_value, source.max_value, source.is_required,
       source.is_filterable, source.sort_order
from public.categories source_category
join public.category_attributes source on source.category_id = source_category.id
join public.categories target on target.slug in ('animals-cats', 'animals-birds', 'animals-horses', 'animals-livestock', 'animals-camels', 'animals-other')
where source_category.slug = 'animals-dogs'
  and source.key in ('species', 'breed', 'age', 'sex', 'quantity', 'color', 'health_description', 'vaccination_details', 'pedigree_details')
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = target.id and existing.key = source.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select category.id, v.key, v.label_en, v.label_ar, v.data_type::public.attribute_data_type,
       v.options, v.min_value::numeric, v.max_value::numeric, v.is_required, v.is_filterable, v.sort_order
from public.categories category
cross join (values
    ('item_type', 'Item type', 'نوع المنتج', 'text', '[]'::jsonb, null, null, false, false, 1),
    ('brand', 'Brand', 'الماركة', 'text', '[]'::jsonb, null, null, false, false, 2),
    ('quantity', 'Quantity', 'الكمية', 'integer', '[]'::jsonb, 1, 100000, false, false, 3),
    ('material', 'Material', 'الخامة', 'text', '[]'::jsonb, null, null, false, false, 4)
) as v(key, label_en, label_ar, data_type, options, min_value, max_value, is_required, is_filterable, sort_order)
where category.slug = 'animals-equipment'
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = category.id and existing.key = v.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select target.id, source.key, source.label_en, source.label_ar, source.data_type,
       source.options, source.min_value, source.max_value, source.is_required,
       source.is_filterable, source.sort_order
from public.categories source_category
join public.category_attributes source on source.category_id = source_category.id
join public.categories target on target.slug in ('animals-feed')
where source_category.slug = 'animals-equipment'
  and source.key in ('item_type', 'brand', 'quantity', 'material')
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = target.id and existing.key = source.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select category.id, v.key, v.label_en, v.label_ar, v.data_type::public.attribute_data_type,
       v.options, v.min_value::numeric, v.max_value::numeric, v.is_required, v.is_filterable, v.sort_order
from public.categories category
cross join (values
    ('service_area', 'Service area', 'نطاق الخدمة', 'text', '[]'::jsonb, null, null, false, false, 1),
    ('pricing_method', 'Pricing method', 'طريقة التسعير', 'select', '[{"value": "fixed", "label_en": "Fixed price", "label_ar": "سعر ثابت"}, {"value": "quotation", "label_en": "Quotation", "label_ar": "حسب المعاينة"}]'::jsonb, null, null, false, false, 2),
    ('availability', 'Availability', 'التوفر', 'text', '[]'::jsonb, null, null, false, true, 3)
) as v(key, label_en, label_ar, data_type, options, min_value, max_value, is_required, is_filterable, sort_order)
where category.slug = 'animals-dog-services'
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = category.id and existing.key = v.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select target.id, source.key, source.label_en, source.label_ar, source.data_type,
       source.options, source.min_value, source.max_value, source.is_required,
       source.is_filterable, source.sort_order
from public.categories source_category
join public.category_attributes source on source.category_id = source_category.id
join public.categories target on target.slug in ('animals-horse-services', 'animals-livestock-services')
where source_category.slug = 'animals-dog-services'
  and source.key in ('service_area', 'pricing_method', 'availability')
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = target.id and existing.key = source.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select category.id, v.key, v.label_en, v.label_ar, v.data_type::public.attribute_data_type,
       v.options, v.min_value::numeric, v.max_value::numeric, v.is_required, v.is_filterable, v.sort_order
from public.categories category
cross join (values
    ('brand', 'Brand', 'الماركة', 'text', '[]'::jsonb, null, null, false, false, 1),
    ('size', 'Size', 'المقاس', 'select', '[{"value": "$size", "label_en": "$size", "label_ar": "$size"}, {"value": "other", "label_en": "Other", "label_ar": "أخرى"}]'::jsonb, null, null, false, false, 2),
    ('color', 'Color', 'اللون', 'text', '[]'::jsonb, null, null, false, false, 3),
    ('material', 'Material', 'الخامة', 'text', '[]'::jsonb, null, null, false, false, 4)
) as v(key, label_en, label_ar, data_type, options, min_value, max_value, is_required, is_filterable, sort_order)
where category.slug = 'fashion-dishdasha'
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = category.id and existing.key = v.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select target.id, source.key, source.label_en, source.label_ar, source.data_type,
       source.options, source.min_value, source.max_value, source.is_required,
       source.is_filterable, source.sort_order
from public.categories source_category
join public.category_attributes source on source.category_id = source_category.id
join public.categories target on target.slug in ('fashion-ghutra', 'fashion-agal', 'fashion-gahfiya', 'fashion-bisht', 'fashion-shirts', 'fashion-tshirts', 'fashion-pants', 'fashion-jackets', 'fashion-socks', 'fashion-hoodies', 'fashion-pullovers', 'fashion-sweatshirts')
where source_category.slug = 'fashion-dishdasha'
  and source.key in ('brand', 'size', 'color', 'material')
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = target.id and existing.key = source.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select category.id, v.key, v.label_en, v.label_ar, v.data_type::public.attribute_data_type,
       v.options, v.min_value::numeric, v.max_value::numeric, v.is_required, v.is_filterable, v.sort_order
from public.categories category
cross join (values
    ('brand', 'Brand', 'الماركة', 'text', '[]'::jsonb, null, null, false, false, 1),
    ('shoe_size', 'Shoe size', 'مقاس الحذاء', 'select', '[{"value": "$size", "label_en": "$size", "label_ar": "$size"}, {"value": "other", "label_en": "Other", "label_ar": "أخرى"}]'::jsonb, null, null, false, false, 2),
    ('color', 'Color', 'اللون', 'text', '[]'::jsonb, null, null, false, false, 3),
    ('material', 'Material', 'الخامة', 'text', '[]'::jsonb, null, null, false, false, 4)
) as v(key, label_en, label_ar, data_type, options, min_value, max_value, is_required, is_filterable, sort_order)
where category.slug = 'fashion-mens-shoes'
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = category.id and existing.key = v.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select category.id, v.key, v.label_en, v.label_ar, v.data_type::public.attribute_data_type,
       v.options, v.min_value::numeric, v.max_value::numeric, v.is_required, v.is_filterable, v.sort_order
from public.categories category
cross join (values
    ('brand', 'Brand', 'الماركة', 'text', '[]'::jsonb, null, null, false, false, 1),
    ('size', 'Size', 'المقاس', 'text', '[]'::jsonb, null, null, false, false, 2),
    ('color', 'Color', 'اللون', 'text', '[]'::jsonb, null, null, false, false, 3),
    ('material', 'Material', 'الخامة', 'text', '[]'::jsonb, null, null, false, false, 4)
) as v(key, label_en, label_ar, data_type, options, min_value, max_value, is_required, is_filterable, sort_order)
where category.slug = 'fashion-mens-accessories'
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = category.id and existing.key = v.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select target.id, source.key, source.label_en, source.label_ar, source.data_type,
       source.options, source.min_value, source.max_value, source.is_required,
       source.is_filterable, source.sort_order
from public.categories source_category
join public.category_attributes source on source.category_id = source_category.id
join public.categories target on target.slug in ('fashion-womens-accessories')
where source_category.slug = 'fashion-mens-accessories'
  and source.key in ('brand', 'size', 'color', 'material')
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = target.id and existing.key = source.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select category.id, v.key, v.label_en, v.label_ar, v.data_type::public.attribute_data_type,
       v.options, v.min_value::numeric, v.max_value::numeric, v.is_required, v.is_filterable, v.sort_order
from public.categories category
cross join (values
    ('brand', 'Brand', 'الماركة', 'text', '[]'::jsonb, null, null, false, false, 1),
    ('color', 'Color', 'اللون', 'text', '[]'::jsonb, null, null, false, false, 2)
) as v(key, label_en, label_ar, data_type, options, min_value, max_value, is_required, is_filterable, sort_order)
where category.slug = 'fashion-personal-care'
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = category.id and existing.key = v.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select category.id, v.key, v.label_en, v.label_ar, v.data_type::public.attribute_data_type,
       v.options, v.min_value::numeric, v.max_value::numeric, v.is_required, v.is_filterable, v.sort_order
from public.categories category
cross join (values
    ('brand', 'Brand', 'الماركة', 'text', '[]'::jsonb, null, null, false, false, 1),
    ('size', 'Size', 'المقاس', 'select', '[{"value": "$size", "label_en": "$size", "label_ar": "$size"}, {"value": "one-size", "label_en": "One Size", "label_ar": "مقاس واحد"}, {"value": "other", "label_en": "Other", "label_ar": "أخرى"}]'::jsonb, null, null, false, false, 2),
    ('color', 'Color', 'اللون', 'text', '[]'::jsonb, null, null, false, false, 3),
    ('material', 'Material', 'الخامة', 'text', '[]'::jsonb, null, null, false, false, 4)
) as v(key, label_en, label_ar, data_type, options, min_value, max_value, is_required, is_filterable, sort_order)
where category.slug = 'fashion-womens-clothing'
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = category.id and existing.key = v.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select category.id, v.key, v.label_en, v.label_ar, v.data_type::public.attribute_data_type,
       v.options, v.min_value::numeric, v.max_value::numeric, v.is_required, v.is_filterable, v.sort_order
from public.categories category
cross join (values
    ('brand', 'Brand', 'الماركة', 'text', '[]'::jsonb, null, null, false, false, 1),
    ('shoe_size', 'Shoe size', 'مقاس الحذاء', 'select', '[{"value": "$size", "label_en": "$size", "label_ar": "$size"}, {"value": "other", "label_en": "Other", "label_ar": "أخرى"}]'::jsonb, null, null, false, false, 2),
    ('color', 'Color', 'اللون', 'text', '[]'::jsonb, null, null, false, false, 3),
    ('material', 'Material', 'الخامة', 'text', '[]'::jsonb, null, null, false, false, 4)
) as v(key, label_en, label_ar, data_type, options, min_value, max_value, is_required, is_filterable, sort_order)
where category.slug = 'fashion-womens-shoes'
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = category.id and existing.key = v.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select category.id, v.key, v.label_en, v.label_ar, v.data_type::public.attribute_data_type,
       v.options, v.min_value::numeric, v.max_value::numeric, v.is_required, v.is_filterable, v.sort_order
from public.categories category
cross join (values
    ('brand', 'Brand', 'الماركة', 'text', '[]'::jsonb, null, null, false, false, 1),
    ('size', 'Size', 'المقاس', 'text', '[]'::jsonb, null, null, false, false, 2),
    ('color', 'Color', 'اللون', 'text', '[]'::jsonb, null, null, false, false, 3),
    ('material', 'Material', 'الخامة', 'text', '[]'::jsonb, null, null, false, false, 4)
) as v(key, label_en, label_ar, data_type, options, min_value, max_value, is_required, is_filterable, sort_order)
where category.slug = 'fashion-womens-bags'
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = category.id and existing.key = v.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select category.id, v.key, v.label_en, v.label_ar, v.data_type::public.attribute_data_type,
       v.options, v.min_value::numeric, v.max_value::numeric, v.is_required, v.is_filterable, v.sort_order
from public.categories category
cross join (values
    ('brand', 'Brand', 'الماركة', 'text', '[]'::jsonb, null, null, false, false, 1),
    ('color', 'Color', 'اللون', 'text', '[]'::jsonb, null, null, false, false, 2)
) as v(key, label_en, label_ar, data_type, options, min_value, max_value, is_required, is_filterable, sort_order)
where category.slug = 'fashion-cosmetics'
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = category.id and existing.key = v.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select category.id, v.key, v.label_en, v.label_ar, v.data_type::public.attribute_data_type,
       v.options, v.min_value::numeric, v.max_value::numeric, v.is_required, v.is_filterable, v.sort_order
from public.categories category
cross join (values
    ('age_group', 'Age group', 'الفئة العمرية', 'select', '[{"value": "infant", "label_en": "Infant", "label_ar": "رضيع"}, {"value": "toddler", "label_en": "Toddler", "label_ar": "طفل صغير"}, {"value": "child", "label_en": "Child", "label_ar": "طفل"}, {"value": "teen", "label_en": "Teen", "label_ar": "يافع"}]'::jsonb, null, null, false, false, 1),
    ('size', 'Size', 'المقاس', 'select', '[{"value": "newborn", "label_en": "Newborn", "label_ar": "حديث الولادة"}, {"value": "0-3m", "label_en": "0–3 months", "label_ar": "0–3 أشهر"}, {"value": "3-6m", "label_en": "3–6 months", "label_ar": "3–6 أشهر"}, {"value": "6-12m", "label_en": "6–12 months", "label_ar": "6–12 شهراً"}, {"value": "1-2y", "label_en": "1–2 years", "label_ar": "1–2 سنة"}, {"value": "2-3y", "label_en": "2–3 years", "label_ar": "2–3 سنوات"}, {"value": "3-4y", "label_en": "3–4 years", "label_ar": "3–4 سنوات"}, {"value": "4-6y", "label_en": "4–6 years", "label_ar": "4–6 سنوات"}, {"value": "6-8y", "label_en": "6–8 years", "label_ar": "6–8 سنوات"}, {"value": "8-10y", "label_en": "8–10 years", "label_ar": "8–10 سنوات"}, {"value": "10-12y", "label_en": "10–12 years", "label_ar": "10–12 سنة"}, {"value": "other", "label_en": "Other", "label_ar": "أخرى"}]'::jsonb, null, null, false, false, 2),
    ('brand', 'Brand', 'الماركة', 'text', '[]'::jsonb, null, null, false, false, 3),
    ('color', 'Color', 'اللون', 'text', '[]'::jsonb, null, null, false, false, 4),
    ('material', 'Material', 'الخامة', 'text', '[]'::jsonb, null, null, false, false, 5)
) as v(key, label_en, label_ar, data_type, options, min_value, max_value, is_required, is_filterable, sort_order)
where category.slug = 'fashion-childrens-clothing'
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = category.id and existing.key = v.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select category.id, v.key, v.label_en, v.label_ar, v.data_type::public.attribute_data_type,
       v.options, v.min_value::numeric, v.max_value::numeric, v.is_required, v.is_filterable, v.sort_order
from public.categories category
cross join (values
    ('age_group', 'Age group', 'الفئة العمرية', 'select', '[{"value": "infant", "label_en": "Infant", "label_ar": "رضيع"}, {"value": "toddler", "label_en": "Toddler", "label_ar": "طفل صغير"}, {"value": "child", "label_en": "Child", "label_ar": "طفل"}, {"value": "teen", "label_en": "Teen", "label_ar": "يافع"}]'::jsonb, null, null, false, false, 1),
    ('shoe_size', 'Shoe size', 'مقاس الحذاء', 'select', '[{"value": "$size", "label_en": "$size", "label_ar": "$size"}, {"value": "other", "label_en": "Other", "label_ar": "أخرى"}]'::jsonb, null, null, false, false, 2),
    ('brand', 'Brand', 'الماركة', 'text', '[]'::jsonb, null, null, false, false, 3),
    ('color', 'Color', 'اللون', 'text', '[]'::jsonb, null, null, false, false, 4)
) as v(key, label_en, label_ar, data_type, options, min_value, max_value, is_required, is_filterable, sort_order)
where category.slug = 'fashion-childrens-shoes'
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = category.id and existing.key = v.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select category.id, v.key, v.label_en, v.label_ar, v.data_type::public.attribute_data_type,
       v.options, v.min_value::numeric, v.max_value::numeric, v.is_required, v.is_filterable, v.sort_order
from public.categories category
cross join (values
    ('age_group', 'Age group', 'الفئة العمرية', 'select', '[{"value": "infant", "label_en": "Infant", "label_ar": "رضيع"}, {"value": "toddler", "label_en": "Toddler", "label_ar": "طفل صغير"}, {"value": "child", "label_en": "Child", "label_ar": "طفل"}, {"value": "teen", "label_en": "Teen", "label_ar": "يافع"}]'::jsonb, null, null, false, false, 1),
    ('brand', 'Brand', 'الماركة', 'text', '[]'::jsonb, null, null, false, false, 2),
    ('color', 'Color', 'اللون', 'text', '[]'::jsonb, null, null, false, false, 3)
) as v(key, label_en, label_ar, data_type, options, min_value, max_value, is_required, is_filterable, sort_order)
where category.slug = 'fashion-toys'
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = category.id and existing.key = v.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select target.id, source.key, source.label_en, source.label_ar, source.data_type,
       source.options, source.min_value, source.max_value, source.is_required,
       source.is_filterable, source.sort_order
from public.categories source_category
join public.category_attributes source on source.category_id = source_category.id
join public.categories target on target.slug in ('fashion-baby-supplies', 'fashion-family-supplies', 'fashion-family-other')
where source_category.slug = 'fashion-toys'
  and source.key in ('age_group', 'brand', 'color')
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = target.id and existing.key = source.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select category.id, v.key, v.label_en, v.label_ar, v.data_type::public.attribute_data_type,
       v.options, v.min_value::numeric, v.max_value::numeric, v.is_required, v.is_filterable, v.sort_order
from public.categories category
cross join (values
    ('brand', 'Brand', 'الماركة', 'text', '[]'::jsonb, null, null, false, false, 1),
    ('material', 'Material', 'الخامة', 'text', '[]'::jsonb, null, null, false, false, 2),
    ('color', 'Color', 'اللون', 'text', '[]'::jsonb, null, null, false, false, 3),
    ('size', 'Size', 'المقاس', 'text', '[]'::jsonb, null, null, false, false, 4),
    ('authenticity_note', 'Authenticity information', 'معلومات الأصالة', 'text', '[]'::jsonb, null, null, false, false, 5)
) as v(key, label_en, label_ar, data_type, options, min_value, max_value, is_required, is_filterable, sort_order)
where category.slug = 'gifts-flowers'
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = category.id and existing.key = v.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select target.id, source.key, source.label_en, source.label_ar, source.data_type,
       source.options, source.min_value, source.max_value, source.is_required,
       source.is_filterable, source.sort_order
from public.categories source_category
join public.category_attributes source on source.category_id = source_category.id
join public.categories target on target.slug in ('gifts-prayer-beads', 'gifts-rings', 'gifts-gemstones', 'gifts-wallets', 'gifts-watches', 'gifts-pens', 'gifts-perfumes', 'gifts-glasses', 'gifts-bags', 'gifts-art', 'gifts-collectibles', 'gifts-incense', 'gifts-other')
where source_category.slug = 'gifts-flowers'
  and source.key in ('brand', 'material', 'color', 'size', 'authenticity_note')
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = target.id and existing.key = source.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select category.id, v.key, v.label_en, v.label_ar, v.data_type::public.attribute_data_type,
       v.options, v.min_value::numeric, v.max_value::numeric, v.is_required, v.is_filterable, v.sort_order
from public.categories category
cross join (values
    ('furniture_type', 'Furniture type', 'نوع الأثاث', 'text', '[]'::jsonb, null, null, false, false, 1),
    ('dimensions', 'Dimensions', 'الأبعاد', 'text', '[]'::jsonb, null, null, false, false, 2),
    ('material', 'Material', 'الخامة', 'text', '[]'::jsonb, null, null, false, false, 3),
    ('color', 'Color', 'اللون', 'text', '[]'::jsonb, null, null, false, false, 4),
    ('quantity', 'Quantity', 'الكمية', 'integer', '[]'::jsonb, 1, 10000, false, false, 5),
    ('delivery_available', 'Delivery', 'التوصيل', 'select', '[{"value": "yes", "label_en": "Available", "label_ar": "متاح"}, {"value": "no", "label_en": "Not available", "label_ar": "غير متاح"}]'::jsonb, null, null, false, false, 6),
    ('assembly_available', 'Assembly', 'التركيب', 'select', '[{"value": "yes", "label_en": "Available", "label_ar": "متاح"}, {"value": "no", "label_en": "Not available", "label_ar": "غير متاح"}]'::jsonb, null, null, false, false, 7)
) as v(key, label_en, label_ar, data_type, options, min_value, max_value, is_required, is_filterable, sort_order)
where category.slug = 'furniture-bedroom'
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = category.id and existing.key = v.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select target.id, source.key, source.label_en, source.label_ar, source.data_type,
       source.options, source.min_value, source.max_value, source.is_required,
       source.is_filterable, source.sort_order
from public.categories source_category
join public.category_attributes source on source.category_id = source_category.id
join public.categories target on target.slug in ('furniture-living', 'furniture-tables', 'furniture-diwaniya', 'furniture-kitchens', 'furniture-decoration', 'furniture-housewares', 'furniture-office', 'furniture-curtains', 'furniture-rugs', 'furniture-carpets', 'furniture-medical-bedding', 'furniture-bedcovers', 'furniture-other')
where source_category.slug = 'furniture-bedroom'
  and source.key in ('furniture_type', 'dimensions', 'material', 'color', 'quantity', 'delivery_available', 'assembly_available')
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = target.id and existing.key = source.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select category.id, v.key, v.label_en, v.label_ar, v.data_type::public.attribute_data_type,
       v.options, v.min_value::numeric, v.max_value::numeric, v.is_required, v.is_filterable, v.sort_order
from public.categories category
cross join (values
    ('furniture_type', 'Furniture type', 'نوع الأثاث', 'text', '[]'::jsonb, null, null, false, false, 1),
    ('quantity', 'Quantity', 'الكمية', 'integer', '[]'::jsonb, 1, 10000, false, false, 2),
    ('color', 'Color', 'اللون', 'text', '[]'::jsonb, null, null, false, false, 3)
) as v(key, label_en, label_ar, data_type, options, min_value, max_value, is_required, is_filterable, sort_order)
where category.slug = 'furniture-buying'
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = category.id and existing.key = v.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select category.id, v.key, v.label_en, v.label_ar, v.data_type::public.attribute_data_type,
       v.options, v.min_value::numeric, v.max_value::numeric, v.is_required, v.is_filterable, v.sort_order
from public.categories category
cross join (values
    ('service_area', 'Service area', 'نطاق الخدمة', 'text', '[]'::jsonb, null, null, false, false, 1),
    ('pricing_method', 'Pricing method', 'طريقة التسعير', 'select', '[{"value": "fixed", "label_en": "Fixed price", "label_ar": "سعر ثابت"}, {"value": "quotation", "label_en": "Quotation", "label_ar": "حسب المعاينة"}]'::jsonb, null, null, false, false, 2),
    ('availability', 'Availability', 'التوفر', 'text', '[]'::jsonb, null, null, false, true, 3)
) as v(key, label_en, label_ar, data_type, options, min_value, max_value, is_required, is_filterable, sort_order)
where category.slug = 'furniture-upholstery'
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = category.id and existing.key = v.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select category.id, v.key, v.label_en, v.label_ar, v.data_type::public.attribute_data_type,
       v.options, v.min_value::numeric, v.max_value::numeric, v.is_required, v.is_filterable, v.sort_order
from public.categories category
cross join (values
    ('item_type', 'Item type', 'نوع المنتج', 'text', '[]'::jsonb, null, null, false, false, 1),
    ('subject', 'Subject', 'المادة', 'text', '[]'::jsonb, null, null, false, false, 2),
    ('brand', 'Brand', 'الماركة', 'text', '[]'::jsonb, null, null, false, false, 3)
) as v(key, label_en, label_ar, data_type, options, min_value, max_value, is_required, is_filterable, sort_order)
where category.slug = 'education-supplies'
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = category.id and existing.key = v.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select category.id, v.key, v.label_en, v.label_ar, v.data_type::public.attribute_data_type,
       v.options, v.min_value::numeric, v.max_value::numeric, v.is_required, v.is_filterable, v.sort_order
from public.categories category
cross join (values
    ('education_level', 'Education level', 'المرحلة', 'select', '[{"value": "primary", "label_en": "Primary", "label_ar": "ابتدائي"}, {"value": "intermediate", "label_en": "Intermediate", "label_ar": "متوسط"}, {"value": "secondary", "label_en": "Secondary", "label_ar": "ثانوي"}, {"value": "university", "label_en": "University", "label_ar": "جامعي"}, {"value": "other", "label_en": "Other", "label_ar": "أخرى"}]'::jsonb, null, null, false, false, 1),
    ('teaching_mode', 'Teaching mode', 'طريقة التدريس', 'select', '[{"value": "online", "label_en": "Online", "label_ar": "عن بعد"}, {"value": "in-person", "label_en": "In-person", "label_ar": "حضوري"}]'::jsonb, null, null, false, false, 2),
    ('area', 'Area', 'المنطقة', 'text', '[]'::jsonb, null, null, false, false, 3),
    ('session_duration', 'Session duration', 'مدة الحصة', 'text', '[]'::jsonb, null, null, false, false, 4),
    ('schedule', 'Schedule', 'الجدول', 'text', '[]'::jsonb, null, null, false, false, 5),
    ('pricing_method', 'Pricing method', 'طريقة التسعير', 'select', '[{"value": "fixed", "label_en": "Fixed price", "label_ar": "سعر ثابت"}, {"value": "quotation", "label_en": "Quotation", "label_ar": "حسب الاتفاق"}]'::jsonb, null, null, false, false, 6)
) as v(key, label_en, label_ar, data_type, options, min_value, max_value, is_required, is_filterable, sort_order)
where category.slug = 'education-arabic'
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = category.id and existing.key = v.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select target.id, source.key, source.label_en, source.label_ar, source.data_type,
       source.options, source.min_value, source.max_value, source.is_required,
       source.is_filterable, source.sort_order
from public.categories source_category
join public.category_attributes source on source.category_id = source_category.id
join public.categories target on target.slug in ('education-english', 'education-french', 'education-biology', 'education-chemistry', 'education-physics', 'education-mathematics', 'education-other-subjects', 'education-university', 'education-services')
where source_category.slug = 'education-arabic'
  and source.key in ('education_level', 'teaching_mode', 'area', 'session_duration', 'schedule', 'pricing_method')
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = target.id and existing.key = source.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select category.id, v.key, v.label_en, v.label_ar, v.data_type::public.attribute_data_type,
       v.options, v.min_value::numeric, v.max_value::numeric, v.is_required, v.is_filterable, v.sort_order
from public.categories category
cross join (values
    ('item_type', 'Item type', 'نوع الغرض', 'text', '[]'::jsonb, null, null, false, false, 1),
    ('brand', 'Brand', 'الماركة', 'text', '[]'::jsonb, null, null, false, false, 2),
    ('quantity', 'Quantity', 'الكمية', 'integer', '[]'::jsonb, 1, 100000, false, false, 3),
    ('material', 'Material', 'الخامة', 'text', '[]'::jsonb, null, null, false, false, 4)
) as v(key, label_en, label_ar, data_type, options, min_value, max_value, is_required, is_filterable, sort_order)
where category.slug = 'miscellaneous-coins'
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = category.id and existing.key = v.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select target.id, source.key, source.label_en, source.label_ar, source.data_type,
       source.options, source.min_value, source.max_value, source.is_required,
       source.is_filterable, source.sort_order
from public.categories source_category
join public.category_attributes source on source.category_id = source_category.id
join public.categories target on target.slug in ('miscellaneous-stamps', 'miscellaneous-instruments', 'miscellaneous-books', 'miscellaneous-wholesale', 'miscellaneous-other')
where source_category.slug = 'miscellaneous-coins'
  and source.key in ('item_type', 'brand', 'quantity', 'material')
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = target.id and existing.key = source.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select category.id, v.key, v.label_en, v.label_ar, v.data_type::public.attribute_data_type,
       v.options, v.min_value::numeric, v.max_value::numeric, v.is_required, v.is_filterable, v.sort_order
from public.categories category
cross join (values
    ('service_area', 'Service area', 'نطاق الخدمة', 'text', '[]'::jsonb, null, null, false, false, 1),
    ('pricing_method', 'Pricing method', 'طريقة التسعير', 'select', '[{"value": "fixed", "label_en": "Fixed price", "label_ar": "سعر ثابت"}, {"value": "quotation", "label_en": "Quotation", "label_ar": "حسب المعاينة"}]'::jsonb, null, null, false, false, 2),
    ('availability', 'Availability', 'التوفر', 'text', '[]'::jsonb, null, null, false, true, 3)
) as v(key, label_en, label_ar, data_type, options, min_value, max_value, is_required, is_filterable, sort_order)
where category.slug = 'miscellaneous-printing'
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = category.id and existing.key = v.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select category.id, v.key, v.label_en, v.label_ar, v.data_type::public.attribute_data_type,
       v.options, v.min_value::numeric, v.max_value::numeric, v.is_required, v.is_filterable, v.sort_order
from public.categories category
cross join (values
    ('item_type', 'Item type', 'نوع الغرض', 'text', '[]'::jsonb, null, null, false, false, 1),
    ('color', 'Color', 'اللون', 'text', '[]'::jsonb, null, null, false, false, 2),
    ('found_details', 'Details', 'التفاصيل', 'text', '[]'::jsonb, null, null, false, false, 3)
) as v(key, label_en, label_ar, data_type, options, min_value, max_value, is_required, is_filterable, sort_order)
where category.slug = 'miscellaneous-lost-found'
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = category.id and existing.key = v.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select category.id, v.key, v.label_en, v.label_ar, v.data_type::public.attribute_data_type,
       v.options, v.min_value::numeric, v.max_value::numeric, v.is_required, v.is_filterable, v.sort_order
from public.categories category
cross join (values
    ('job_classification', 'Job classification', 'تصنيف الوظيفة', 'select', '[{"value": "accounting", "label_en": "Accounting", "label_ar": "محاسبة"}, {"value": "administration", "label_en": "Administration", "label_ar": "إدارة"}, {"value": "technology", "label_en": "Technology", "label_ar": "تقنية"}, {"value": "architecture", "label_en": "Architecture", "label_ar": "عمارة"}, {"value": "engineering", "label_en": "Engineering", "label_ar": "هندسة"}, {"value": "manufacturing", "label_en": "Manufacturing", "label_ar": "تصنيع"}, {"value": "medicine", "label_en": "Medicine", "label_ar": "طب"}, {"value": "healthcare", "label_en": "Healthcare", "label_ar": "رعاية صحية"}, {"value": "freelance", "label_en": "Freelance", "label_ar": "عمل حر"}, {"value": "restaurants", "label_en": "Restaurants", "label_ar": "مطاعم"}, {"value": "hospitality", "label_en": "Hospitality", "label_ar": "ضيافة"}, {"value": "drivers", "label_en": "Drivers", "label_ar": "سائقون"}, {"value": "law", "label_en": "Law", "label_ar": "قانون"}, {"value": "marketing", "label_en": "Marketing", "label_ar": "تسويق"}, {"value": "human-resources", "label_en": "Human Resources", "label_ar": "موارد بشرية"}, {"value": "cashier", "label_en": "Cashier", "label_ar": "كاشير"}, {"value": "secretarial", "label_en": "Secretarial", "label_ar": "سكرتارية"}, {"value": "sales", "label_en": "Sales", "label_ar": "مبيعات"}, {"value": "other", "label_en": "Other", "label_ar": "أخرى"}]'::jsonb, null, null, true, true, 1),
    ('salary_type', 'Salary', 'الراتب', 'select', '[{"value": "fixed", "label_en": "Fixed salary", "label_ar": "راتب ثابت"}, {"value": "range", "label_en": "Salary range", "label_ar": "نطاق راتب"}, {"value": "negotiable", "label_en": "Negotiable", "label_ar": "قابل للتفاوض"}]'::jsonb, null, null, true, true, 2),
    ('salary_min', 'Salary (KWD)', 'الراتب (د.ك)', 'number', '[]'::jsonb, 0, 1000000, false, false, 3),
    ('salary_max', 'Maximum salary (KWD)', 'أعلى راتب (د.ك)', 'number', '[]'::jsonb, 0, 1000000, false, false, 4),
    ('working_hours', 'Working hours', 'ساعات العمل', 'text', '[]'::jsonb, null, null, true, false, 5),
    ('employment_type', 'Employment type', 'نوع الدوام', 'select', '[{"value": "full-time", "label_en": "Full-time", "label_ar": "دوام كامل"}, {"value": "part-time", "label_en": "Part-time", "label_ar": "دوام جزئي"}]'::jsonb, null, null, false, true, 6),
    ('working_days', 'Working days', 'أيام العمل', 'text', '[]'::jsonb, null, null, false, false, 7),
    ('qualification', 'Qualification', 'المؤهل', 'select', '[{"value": "secondary", "label_en": "Secondary School", "label_ar": "ثانوية"}, {"value": "diploma", "label_en": "Diploma", "label_ar": "دبلوم"}, {"value": "bachelor", "label_en": "Bachelor’s", "label_ar": "بكالوريوس"}, {"value": "master", "label_en": "Master’s", "label_ar": "ماجستير"}, {"value": "phd", "label_en": "PhD", "label_ar": "دكتوراه"}, {"value": "other", "label_en": "Other", "label_ar": "أخرى"}]'::jsonb, null, null, false, true, 8),
    ('work_mode', 'Work mode', 'طريقة العمل', 'select', '[{"value": "on-site", "label_en": "On-site", "label_ar": "حضوري"}, {"value": "remote", "label_en": "Remote", "label_ar": "عن بعد"}, {"value": "hybrid", "label_en": "Hybrid", "label_ar": "مختلط"}]'::jsonb, null, null, false, true, 9),
    ('area', 'Area', 'المنطقة', 'text', '[]'::jsonb, null, null, false, false, 10),
    ('skills', 'Skills', 'المهارات', 'multi_select', '[{"value": "communication", "label_en": "Communication", "label_ar": "تواصل"}, {"value": "customer-service", "label_en": "Customer service", "label_ar": "خدمة عملاء"}, {"value": "office", "label_en": "Office software", "label_ar": "برامج مكتبية"}, {"value": "accounting", "label_en": "Accounting", "label_ar": "محاسبة"}, {"value": "sales", "label_en": "Sales", "label_ar": "مبيعات"}, {"value": "driving", "label_en": "Driving", "label_ar": "قيادة"}, {"value": "cooking", "label_en": "Cooking", "label_ar": "طبخ"}, {"value": "programming", "label_en": "Programming", "label_ar": "برمجة"}, {"value": "design", "label_en": "Design", "label_ar": "تصميم"}, {"value": "management", "label_en": "Management", "label_ar": "إدارة"}, {"value": "other", "label_en": "Other", "label_ar": "أخرى"}]'::jsonb, null, null, false, true, 11),
    ('custom_skills', 'Custom skills', 'مهارات إضافية', 'text', '[]'::jsonb, null, null, false, false, 12),
    ('experience_band', 'Experience', 'الخبرة', 'select', '[{"value": "none", "label_en": "No experience", "label_ar": "بدون خبرة"}, {"value": "1-2", "label_en": "1–2 years", "label_ar": "1–2 سنة"}, {"value": "3-5", "label_en": "3–5 years", "label_ar": "3–5 سنوات"}, {"value": "5-plus", "label_en": "More than 5 years", "label_ar": "أكثر من 5 سنوات"}]'::jsonb, null, null, false, true, 13),
    ('application_deadline', 'Application deadline', 'آخر موعد للتقديم', 'date', '[]'::jsonb, null, null, false, false, 14),
    ('benefits', 'Benefits', 'المزايا', 'multi_select', '[{"value": "health-insurance", "label_en": "Health Insurance", "label_ar": "تأمين صحي"}, {"value": "housing", "label_en": "Housing", "label_ar": "سكن"}, {"value": "transportation", "label_en": "Transportation", "label_ar": "مواصلات"}, {"value": "commissions", "label_en": "Commissions", "label_ar": "عمولات"}, {"value": "custom", "label_en": "Custom Benefits", "label_ar": "مزايا أخرى"}]'::jsonb, null, null, false, false, 15),
    ('custom_benefits', 'Custom benefits', 'مزايا إضافية', 'text', '[]'::jsonb, null, null, false, false, 16),
    ('contract_type', 'Contract type', 'نوع العقد', 'select', '[{"value": "permanent", "label_en": "Permanent", "label_ar": "دائم"}, {"value": "temporary", "label_en": "Temporary", "label_ar": "مؤقت"}, {"value": "seasonal", "label_en": "Seasonal", "label_ar": "موسمي"}, {"value": "internship", "label_en": "Internship", "label_ar": "تدريب"}]'::jsonb, null, null, false, false, 17),
    ('seniority', 'Seniority', 'المستوى', 'select', '[{"value": "junior", "label_en": "Junior", "label_ar": "مبتدئ"}, {"value": "mid", "label_en": "Mid-level", "label_ar": "متوسط"}, {"value": "senior", "label_en": "Senior", "label_ar": "خبير"}, {"value": "lead", "label_en": "Lead", "label_ar": "قيادي"}, {"value": "other", "label_en": "Other", "label_ar": "أخرى"}]'::jsonb, null, null, false, false, 18),
    ('languages', 'Languages and proficiency', 'اللغات ومستواها', 'multi_select', '[{"value": "${language.$1}-${level.$1}", "label_en": "${language.$2} — ${level.$2}", "label_ar": "${language.$3} — ${level.$3}"}]'::jsonb, null, null, false, false, 19),
    ('company_name', 'Company name', 'اسم الشركة', 'text', '[]'::jsonb, null, null, false, false, 20),
    ('nationality', 'Nationality', 'الجنسية', 'multi_select', '[{"value": "all", "label_en": "All Nationalities", "label_ar": "كل الجنسيات"}, {"value": "kuwaiti", "label_en": "Kuwaiti", "label_ar": "كويتي"}, {"value": "saudi", "label_en": "Saudi", "label_ar": "سعودي"}, {"value": "emirati", "label_en": "Emirati", "label_ar": "إماراتي"}, {"value": "qatari", "label_en": "Qatari", "label_ar": "قطري"}, {"value": "bahraini", "label_en": "Bahraini", "label_ar": "بحريني"}, {"value": "omani", "label_en": "Omani", "label_ar": "عماني"}, {"value": "other", "label_en": "Other", "label_ar": "أخرى"}]'::jsonb, null, null, false, false, 21),
    ('gender_preference', 'Gender preference', 'تفضيل الجنس', 'select', '[{"value": "all", "label_en": "All", "label_ar": "الجميع"}, {"value": "male", "label_en": "Male", "label_ar": "ذكر"}, {"value": "female", "label_en": "Female", "label_ar": "أنثى"}]'::jsonb, null, null, false, false, 22),
    ('direct_contact', 'Direct contact', 'تواصل مباشر', 'select', '[{"value": "yes", "label_en": "Yes", "label_ar": "نعم"}, {"value": "no", "label_en": "No", "label_ar": "لا"}]'::jsonb, null, null, false, false, 23)
) as v(key, label_en, label_ar, data_type, options, min_value, max_value, is_required, is_filterable, sort_order)
where category.slug = 'jobs-vacancies'
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = category.id and existing.key = v.key
  );

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, min_value, max_value,
  is_required, is_filterable, sort_order)
select category.id, v.key, v.label_en, v.label_ar, v.data_type::public.attribute_data_type,
       v.options, v.min_value::numeric, v.max_value::numeric, v.is_required, v.is_filterable, v.sort_order
from public.categories category
cross join (values
    ('job_classification', 'Job classification', 'تصنيف الوظيفة', 'select', '[{"value": "accounting", "label_en": "Accounting", "label_ar": "محاسبة"}, {"value": "administration", "label_en": "Administration", "label_ar": "إدارة"}, {"value": "technology", "label_en": "Technology", "label_ar": "تقنية"}, {"value": "architecture", "label_en": "Architecture", "label_ar": "عمارة"}, {"value": "engineering", "label_en": "Engineering", "label_ar": "هندسة"}, {"value": "manufacturing", "label_en": "Manufacturing", "label_ar": "تصنيع"}, {"value": "medicine", "label_en": "Medicine", "label_ar": "طب"}, {"value": "healthcare", "label_en": "Healthcare", "label_ar": "رعاية صحية"}, {"value": "freelance", "label_en": "Freelance", "label_ar": "عمل حر"}, {"value": "restaurants", "label_en": "Restaurants", "label_ar": "مطاعم"}, {"value": "hospitality", "label_en": "Hospitality", "label_ar": "ضيافة"}, {"value": "drivers", "label_en": "Drivers", "label_ar": "سائقون"}, {"value": "law", "label_en": "Law", "label_ar": "قانون"}, {"value": "marketing", "label_en": "Marketing", "label_ar": "تسويق"}, {"value": "human-resources", "label_en": "Human Resources", "label_ar": "موارد بشرية"}, {"value": "cashier", "label_en": "Cashier", "label_ar": "كاشير"}, {"value": "secretarial", "label_en": "Secretarial", "label_ar": "سكرتارية"}, {"value": "sales", "label_en": "Sales", "label_ar": "مبيعات"}, {"value": "other", "label_en": "Other", "label_ar": "أخرى"}]'::jsonb, null, null, true, true, 1),
    ('salary_type', 'Salary', 'الراتب', 'select', '[{"value": "fixed", "label_en": "Fixed salary", "label_ar": "راتب ثابت"}, {"value": "range", "label_en": "Salary range", "label_ar": "نطاق راتب"}, {"value": "negotiable", "label_en": "Negotiable", "label_ar": "قابل للتفاوض"}]'::jsonb, null, null, true, true, 2),
    ('salary_min', 'Expected salary (KWD)', 'الراتب المتوقع (د.ك)', 'number', '[]'::jsonb, 0, 1000000, false, false, 3),
    ('salary_max', 'Maximum expected salary (KWD)', 'أعلى راتب متوقع (د.ك)', 'number', '[]'::jsonb, 0, 1000000, false, false, 4),
    ('working_hours', 'Working hours', 'ساعات العمل', 'text', '[]'::jsonb, null, null, true, false, 5),
    ('employment_type', 'Employment type', 'نوع الدوام', 'select', '[{"value": "full-time", "label_en": "Full-time", "label_ar": "دوام كامل"}, {"value": "part-time", "label_en": "Part-time", "label_ar": "دوام جزئي"}]'::jsonb, null, null, false, true, 6),
    ('experience_years', 'Experience in years', 'سنوات الخبرة', 'integer', '[]'::jsonb, 0, 60, false, false, 7),
    ('qualification', 'Qualification', 'المؤهل', 'select', '[{"value": "secondary", "label_en": "Secondary School", "label_ar": "ثانوية"}, {"value": "diploma", "label_en": "Diploma", "label_ar": "دبلوم"}, {"value": "bachelor", "label_en": "Bachelor’s", "label_ar": "بكالوريوس"}, {"value": "master", "label_en": "Master’s", "label_ar": "ماجستير"}, {"value": "phd", "label_en": "PhD", "label_ar": "دكتوراه"}, {"value": "other", "label_en": "Other", "label_ar": "أخرى"}]'::jsonb, null, null, false, true, 8),
    ('work_mode', 'Work mode', 'طريقة العمل', 'select', '[{"value": "on-site", "label_en": "On-site", "label_ar": "حضوري"}, {"value": "remote", "label_en": "Remote", "label_ar": "عن بعد"}, {"value": "hybrid", "label_en": "Hybrid", "label_ar": "مختلط"}]'::jsonb, null, null, false, true, 9),
    ('area', 'Preferred area', 'المنطقة المفضلة', 'text', '[]'::jsonb, null, null, false, false, 10),
    ('skills', 'Skills', 'المهارات', 'multi_select', '[{"value": "communication", "label_en": "Communication", "label_ar": "تواصل"}, {"value": "customer-service", "label_en": "Customer service", "label_ar": "خدمة عملاء"}, {"value": "office", "label_en": "Office software", "label_ar": "برامج مكتبية"}, {"value": "accounting", "label_en": "Accounting", "label_ar": "محاسبة"}, {"value": "sales", "label_en": "Sales", "label_ar": "مبيعات"}, {"value": "driving", "label_en": "Driving", "label_ar": "قيادة"}, {"value": "cooking", "label_en": "Cooking", "label_ar": "طبخ"}, {"value": "programming", "label_en": "Programming", "label_ar": "برمجة"}, {"value": "design", "label_en": "Design", "label_ar": "تصميم"}, {"value": "management", "label_en": "Management", "label_ar": "إدارة"}, {"value": "other", "label_en": "Other", "label_ar": "أخرى"}]'::jsonb, null, null, false, true, 11),
    ('custom_skills', 'Custom skills', 'مهارات إضافية', 'text', '[]'::jsonb, null, null, false, false, 12),
    ('languages', 'Languages and proficiency', 'اللغات ومستواها', 'multi_select', '[{"value": "${language.$1}-${level.$1}", "label_en": "${language.$2} — ${level.$2}", "label_ar": "${language.$3} — ${level.$3}"}]'::jsonb, null, null, false, false, 13),
    ('driving_license', 'Driving license', 'رخصة قيادة', 'select', '[{"value": "yes", "label_en": "Yes", "label_ar": "نعم"}, {"value": "no", "label_en": "No", "label_ar": "لا"}]'::jsonb, null, null, false, false, 14),
    ('license_type', 'Driving license type', 'نوع الرخصة', 'select', '[{"value": "private", "label_en": "Private", "label_ar": "خاصة"}, {"value": "light", "label_en": "Light", "label_ar": "خفيفة"}, {"value": "heavy", "label_en": "Heavy", "label_ar": "ثقيلة"}, {"value": "motorcycle", "label_en": "Motorcycle", "label_ar": "دراجة"}, {"value": "other", "label_en": "Other", "label_ar": "أخرى"}]'::jsonb, null, null, false, false, 15),
    ('availability', 'Availability', 'التوفر', 'select', '[{"value": "immediately", "label_en": "Immediately", "label_ar": "فوراً"}, {"value": "week", "label_en": "Within a Week", "label_ar": "خلال أسبوع"}, {"value": "month", "label_en": "Within a Month", "label_ar": "خلال شهر"}, {"value": "date", "label_en": "Specific Date", "label_ar": "تاريخ محدد"}]'::jsonb, null, null, false, true, 16),
    ('available_on', 'Available on', 'متاح بتاريخ', 'date', '[]'::jsonb, null, null, false, false, 17),
    ('age', 'Age', 'العمر', 'integer', '[]'::jsonb, 16, 80, false, false, 18),
    ('nationality_choice', 'Nationality', 'الجنسية', 'select', '[{"value": "undisclosed", "label_en": "Prefer Not to Disclose", "label_ar": "أفضل عدم الإفصاح"}, {"value": "kuwaiti", "label_en": "Kuwaiti", "label_ar": "كويتي"}, {"value": "saudi", "label_en": "Saudi", "label_ar": "سعودي"}, {"value": "emirati", "label_en": "Emirati", "label_ar": "إماراتي"}, {"value": "qatari", "label_en": "Qatari", "label_ar": "قطري"}, {"value": "bahraini", "label_en": "Bahraini", "label_ar": "بحريني"}, {"value": "omani", "label_en": "Omani", "label_ar": "عماني"}, {"value": "other", "label_en": "Other", "label_ar": "أخرى"}]'::jsonb, null, null, false, false, 19),
    ('working_days', 'Preferred working days', 'أيام العمل المفضلة', 'text', '[]'::jsonb, null, null, false, false, 20),
    ('contract_type', 'Contract type', 'نوع العقد', 'select', '[{"value": "permanent", "label_en": "Permanent", "label_ar": "دائم"}, {"value": "temporary", "label_en": "Temporary", "label_ar": "مؤقت"}, {"value": "seasonal", "label_en": "Seasonal", "label_ar": "موسمي"}, {"value": "internship", "label_en": "Internship", "label_ar": "تدريب"}]'::jsonb, null, null, false, false, 21),
    ('summary', 'Professional summary', 'نبذة مهنية', 'text', '[]'::jsonb, null, null, false, false, 22)
) as v(key, label_en, label_ar, data_type, options, min_value, max_value, is_required, is_filterable, sort_order)
where category.slug = 'jobs-seekers'
  and not exists (
    select 1 from public.category_attributes existing
    where existing.category_id = category.id and existing.key = v.key
  );

create or replace function public.search_listings(
  p_query text default null,
  p_category_id uuid default null,
  p_country_id uuid default null,
  p_city_id uuid default null,
  p_district_id uuid default null,
  p_min_price numeric default null,
  p_max_price numeric default null,
  p_condition public.listing_condition default null,
  p_attributes jsonb default null,
  p_attribute_ranges jsonb default null,
  p_company_id uuid default null,
  p_owner_id uuid default null,
  p_sort text default 'newest',
  p_cursor_value text default null,
  p_cursor_id uuid default null,
  p_limit integer default 20
)
returns setof public.listings
language plpgsql
stable
set search_path = ''
as $$
declare
  v_sql text;
  v_where text[] := array['l.status in (''active'', ''reserved'')', 'l.expires_at > now()'];
  v_order text;
  v_limit integer := least(greatest(coalesce(p_limit, 20), 1), 50);
  v_offset integer := 0;
  v_query tsquery := private.listing_search_query(p_query);
  v_key text;
  v_range jsonb;
  v_attributes jsonb;
  v_application text;
begin
  v_attributes := p_attributes;
  if v_attributes is not null and v_attributes ? 'application_status' then
    v_application := v_attributes ->> 'application_status';
    v_attributes := v_attributes - 'application_status';
    if v_application not in ('open', 'closed') then
      raise exception 'invalid_application_status' using errcode = '22023';
    end if;
  end if;
  if v_query is not null then
    v_where := v_where || text 'l.search_vector @@ $1';
  end if;
  if p_category_id is not null then
    v_where := v_where || text 'l.category_id in (select c.id from public.categories c where c.id = $2 or c.parent_id = $2)';
  end if;
  if p_country_id is not null then v_where := v_where || text 'l.country_id = $3'; end if;
  if p_city_id is not null then v_where := v_where || text 'l.city_id = $4'; end if;
  if p_district_id is not null then v_where := v_where || text 'l.district_id = $5'; end if;
  if p_min_price is not null then v_where := v_where || text 'l.price_kwd >= $6'; end if;
  if p_max_price is not null then v_where := v_where || text 'l.price_kwd <= $7'; end if;
  if p_condition is not null then v_where := v_where || text 'l.condition = $8'; end if;
  if v_attributes is not null and jsonb_typeof(v_attributes) = 'object' and v_attributes <> '{}'::jsonb then
    v_where := v_where || text 'l.attributes @> $9';
  end if;
  if v_application = 'open' then
    v_where := v_where || text '(jsonb_typeof(l.attributes -> ''application_deadline'') is distinct from ''string'' or (l.attributes ->> ''application_deadline'') !~ ''^[0-9]{4}-[0-9]{2}-[0-9]{2}$'' or (l.attributes ->> ''application_deadline'')::date >= current_date)';
  elsif v_application = 'closed' then
    v_where := v_where || text '(jsonb_typeof(l.attributes -> ''application_deadline'') = ''string'' and (l.attributes ->> ''application_deadline'') ~ ''^[0-9]{4}-[0-9]{2}-[0-9]{2}$'' and (l.attributes ->> ''application_deadline'')::date < current_date)';
  end if;
  if p_company_id is not null then v_where := v_where || text 'l.company_id = $10'; end if;
  if p_owner_id is not null then v_where := v_where || text 'l.owner_id = $11'; end if;

  if p_attribute_ranges is not null and jsonb_typeof(p_attribute_ranges) = 'object' then
    for v_key, v_range in select * from jsonb_each(p_attribute_ranges) loop
      if v_key !~ '^[a-z][a-z0-9_]{0,39}$' or jsonb_typeof(v_range) <> 'object' then
        raise exception 'invalid_attribute_range' using errcode = '22023';
      end if;
      if jsonb_typeof(v_range -> 'min') = 'number' then
        v_where := v_where || format(
          '(case when jsonb_typeof(l.attributes -> %L) = ''number'' then (l.attributes ->> %L)::numeric end) >= %s',
          v_key, v_key, (v_range ->> 'min')::numeric);
      end if;
      if jsonb_typeof(v_range -> 'max') = 'number' then
        v_where := v_where || format(
          '(case when jsonb_typeof(l.attributes -> %L) = ''number'' then (l.attributes ->> %L)::numeric end) <= %s',
          v_key, v_key, (v_range ->> 'max')::numeric);
      end if;
    end loop;
  end if;

  case coalesce(p_sort, 'newest')
    when 'newest' then
      if p_cursor_value is not null and p_cursor_id is not null then
        v_where := v_where || text '(l.ranked_at, l.id) < ($12::timestamptz, $13)';
      end if;
      v_order := 'l.ranked_at desc, l.id desc';
    when 'price_asc' then
      v_where := v_where || text 'l.price_kwd is not null';
      if p_cursor_value is not null and p_cursor_id is not null then
        v_where := v_where || text '(l.price_kwd, l.id) > ($12::numeric, $13)';
      end if;
      v_order := 'l.price_kwd asc, l.id asc';
    when 'price_desc' then
      v_where := v_where || text 'l.price_kwd is not null';
      if p_cursor_value is not null and p_cursor_id is not null then
        v_where := v_where || text '(l.price_kwd, l.id) < ($12::numeric, $13)';
      end if;
      v_order := 'l.price_kwd desc, l.id desc';
    when 'relevance' then
      if v_query is null then
        v_order := 'l.ranked_at desc, l.id desc';
      else
        v_order := 'ts_rank(l.search_vector, $1) desc, l.ranked_at desc, l.id desc';
      end if;
      v_offset := least(greatest(coalesce(p_cursor_value, '0')::integer, 0), 200);
    else
      raise exception 'invalid_sort' using errcode = '22023';
  end case;

  v_sql := format(
    'select l.* from public.listings l where %s order by %s limit %s offset %s',
    array_to_string(v_where, ' and '), v_order, v_limit, v_offset);

  return query execute v_sql
    using v_query, p_category_id, p_country_id, p_city_id, p_district_id, p_min_price, p_max_price,
          p_condition, v_attributes, p_company_id, p_owner_id, p_cursor_value, p_cursor_id;
end
$$;

-- Same category and country, ranked by title similarity then price proximity.
-- Candidates are capped to the 300 newest live listings to bound the cost.

create or replace function private.enforce_job_listing_attributes()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_slug text;
  v_type text;
  v_min numeric;
  v_max numeric;
begin
  select category.slug into v_slug
  from public.categories category
  where category.id = new.category_id;
  if v_slug not in ('jobs-vacancies', 'jobs-seekers') or new.status = 'draft' then
    return new;
  end if;
  v_type := new.attributes ->> 'salary_type';
  if v_type = 'negotiable' then
    return new;
  end if;
  if v_type not in ('fixed', 'range')
     or jsonb_typeof(new.attributes -> 'salary_min') is distinct from 'number'
     or jsonb_typeof(new.attributes -> 'salary_max') is distinct from 'number' then
    raise exception 'invalid_attributes' using errcode = '23514';
  end if;
  v_min := (new.attributes ->> 'salary_min')::numeric;
  v_max := (new.attributes ->> 'salary_max')::numeric;
  if v_min < 0 or v_max < v_min or (v_type = 'fixed' and v_min <> v_max) then
    raise exception 'invalid_attributes' using errcode = '23514';
  end if;
  return new;
end
$$;

revoke all on function private.enforce_job_listing_attributes() from public, anon, authenticated;
grant execute on function private.enforce_job_listing_attributes() to authenticated;

drop trigger if exists listings_36_job_attributes on public.listings;
create trigger listings_36_job_attributes
  before insert or update of category_id, status, attributes on public.listings
  for each row execute function private.enforce_job_listing_attributes();
