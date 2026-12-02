-- Hide Landscaping from public navigation and store the homepage
-- category order. Garden Design stays. Landscaping listings keep their
-- category id because landscaping is not the same service as garden
-- design, maintenance, or any other agriculture row.
-- Nothing is deleted. Not applied from the app.

update public.categories
set is_active = false
where slug = 'contracting-landscaping'
  and name_en = 'Landscaping'
  and name_ar = 'تنسيق الحدائق'
  and is_active;

update public.categories as category
set sort_order = ordered.sort_order
from (
  values
    ('vehicles', 1),
    ('real-estate', 2),
    ('electronics', 3),
    ('contracting', 4),
    ('digital-stores', 5),
    ('camping', 6),
    ('sports', 7),
    ('fashion-family', 8),
    ('gifts', 9),
    ('furniture', 10),
    ('jobs', 11),
    ('services', 12),
    ('animals', 13),
    ('agriculture', 14),
    ('education', 15),
    ('fashion-toys', 16),
    ('miscellaneous', 17)
) as ordered(slug, sort_order)
where category.slug = ordered.slug
  and category.parent_id is null
  and category.sort_order is distinct from ordered.sort_order::smallint;
