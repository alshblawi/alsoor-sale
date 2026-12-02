-- Local migration. Not applied to the remote database.
--
-- Run this file manually in the Supabase SQL editor after review.
-- It adds the homepage selling/buying headline only. It does not change
-- listings, pins, or any other table.
--
-- The headline shown on the home screen is currently a Flutter string:
--   English: Buy and Sell Across the Gulf
--   Arabic:  بيع واشتري في دول الخليج
-- Administrators replace those two strings here. Everyone can read the row.
-- Only private.assert_admin() can change it.

create table public.homepage_copy (
  id boolean primary key default true check (id),
  headline_en text not null,
  headline_ar text not null,
  updated_at timestamptz not null default now(),
  constraint homepage_copy_headline_en_length check (
    char_length(headline_en) between 1 and 120
  ),
  constraint homepage_copy_headline_ar_length check (
    char_length(headline_ar) between 1 and 120
  )
);

insert into public.homepage_copy (headline_en, headline_ar)
values ('Buy and Sell Across the Gulf', 'بيع واشتري في دول الخليج');

alter table public.homepage_copy enable row level security;

revoke all on public.homepage_copy from public, anon, authenticated, service_role;
grant select on public.homepage_copy to anon, authenticated;

create policy "anyone reads homepage copy"
  on public.homepage_copy
  for select
  to anon, authenticated
  using (true);

create function public.admin_set_homepage_copy(
  p_headline_en text,
  p_headline_ar text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_en text := btrim(coalesce(p_headline_en, ''));
  v_ar text := btrim(coalesce(p_headline_ar, ''));
begin
  perform private.assert_admin();
  if char_length(v_en) not between 1 and 120
     or char_length(v_ar) not between 1 and 120 then
    raise exception 'invalid_homepage_copy' using errcode = '23514';
  end if;

  update public.homepage_copy
  set headline_en = v_en,
      headline_ar = v_ar,
      updated_at = now()
  where id;
  if not found then
    insert into public.homepage_copy (id, headline_en, headline_ar)
    values (true, v_en, v_ar);
  end if;

  perform private.log_admin_action(
    'homepage_copy_updated',
    'homepage_copy',
    null,
    jsonb_build_object('headline_en', v_en, 'headline_ar', v_ar)
  );
end
$$;

revoke all on function public.admin_set_homepage_copy(text, text)
  from public, anon, authenticated, service_role;
grant execute on function public.admin_set_homepage_copy(text, text)
  to authenticated;
