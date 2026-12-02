-- Rename the video-game category label. The slug and row id stay the same,
-- so existing advertisements keep their category.

update public.categories
set name_en = 'Game Discs',
    name_ar = 'أشرطة ألعاب'
where slug = 'electronics-video-games'
  and (
    name_en is distinct from 'Game Discs'
    or name_ar is distinct from 'أشرطة ألعاب'
  );
