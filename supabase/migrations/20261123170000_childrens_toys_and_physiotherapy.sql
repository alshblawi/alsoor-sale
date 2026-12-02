-- Children's Toys becomes its own homepage category by reusing the
-- existing fashion-toys row. Physiotherapy is added under Sports.
-- Video games stay under Electronics. Listings keep their category ids.
-- Nothing is deleted. Not deployed.

update public.categories
set parent_id = null,
    name_en = 'Children''s Toys',
    name_ar = 'ألعاب الأطفال'
where slug = 'fashion-toys'
  and (
    parent_id is not null
    or name_en is distinct from 'Children''s Toys'
    or name_ar is distinct from 'ألعاب الأطفال'
  );

insert into public.categories (slug, parent_id, name_en, name_ar, icon, sort_order)
select 'sports-physiotherapy', parent.id, 'Physiotherapy', 'العلاج الطبيعي', 'healing', 40
from public.categories as parent
where parent.slug = 'sports'
on conflict (slug) do update
set parent_id = excluded.parent_id,
    name_en = excluded.name_en,
    name_ar = excluded.name_ar;

-- If a draft games root exists, put its gaming rows back under Electronics
-- and keep the games row as a child instead of deleting it.
update public.categories as child
set parent_id = electronics.id
from public.categories as games
join public.categories as electronics on electronics.slug = 'electronics'
where games.slug = 'games'
  and games.parent_id is null
  and child.parent_id = games.id
  and child.slug in (
    'electronics-playstation',
    'electronics-nintendo-switch',
    'electronics-xbox',
    'electronics-video-games',
    'electronics-gaming-accounts',
    'electronics-gaming-cards',
    'electronics-gaming'
  )
  and child.parent_id is distinct from electronics.id;

update public.categories as games
set parent_id = electronics.id,
    name_en = 'Games',
    name_ar = 'الألعاب'
from public.categories as electronics
where games.slug = 'games'
  and games.parent_id is null
  and electronics.slug = 'electronics';
