-- Expandable brand, device, and model catalog.
-- Existing listing rows, category_attributes, and bundled app choices are not rewritten.
-- New rows appear in filters without an application update.
-- Not deployed.

create table if not exists public.market_catalog (
  id bigint generated always as identity primary key,
  family text not null,
  attribute_key text not null,
  parent_value text not null default '',
  value text not null,
  label_en text not null,
  label_ar text not null,
  sort_order integer not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  constraint market_catalog_value_len check (char_length(value) between 1 and 80),
  constraint market_catalog_label_len check (
    char_length(label_en) between 1 and 120
    and char_length(label_ar) between 1 and 120
  ),
  constraint market_catalog_unique unique (family, attribute_key, parent_value, value)
);

comment on table public.market_catalog is
  'Additive brand and model choices. parent_value is the selected brand, species, or platform. Empty parent_value applies to the whole family.';

alter table public.market_catalog enable row level security;

do $$
begin
  if not exists (
    select 1
    from pg_policies
    where schemaname = 'public'
      and tablename = 'market_catalog'
      and policyname = 'market_catalog_read'
  ) then
    create policy market_catalog_read
      on public.market_catalog
      for select
      to anon, authenticated
      using (is_active);
  end if;
end $$;

grant select on public.market_catalog to anon, authenticated;
