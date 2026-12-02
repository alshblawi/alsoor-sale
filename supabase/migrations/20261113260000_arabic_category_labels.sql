-- Correct the stored Arabic label for game discs.
-- The category id and slug stay the same, so existing advertisements
-- keep their category. This does not insert a new row.

update public.categories
set name_ar = 'أشرطة العاب'
where slug = 'electronics-video-games'
  and name_ar is distinct from 'أشرطة العاب';
