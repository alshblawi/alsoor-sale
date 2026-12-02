-- Remote content and feature switches for installed apps.
--
-- The row holds text, booleans, and slug lists. It does not contain code and
-- the client must not execute anything stored here. A missing row or a failed
-- read keeps the app on its built-in defaults.
--
-- Everyone can read the single row. Only private.assert_admin() can change it.
-- Banners and homepage_copy stay the existing promotional and headline paths.
--
-- Rollback: drop function public.admin_set_remote_config and table
-- public.app_remote_config. Do not run this file from the app.

create table public.app_remote_config (
  id boolean primary key default true check (id),
  maintenance boolean not null default false,
  maintenance_message_en text not null default '',
  maintenance_message_ar text not null default '',
  announcement_en text not null default '',
  announcement_ar text not null default '',
  promo_title_en text not null default '',
  promo_title_ar text not null default '',
  promo_body_en text not null default '',
  promo_body_ar text not null default '',
  hidden_category_slugs text[] not null default '{}',
  hidden_sections text[] not null default '{}',
  disabled_features text[] not null default '{}',
  ios_disabled_features text[] not null default '{}',
  android_disabled_features text[] not null default '{}',
  updated_at timestamptz not null default now(),
  constraint app_remote_config_maintenance_en_length check (
    char_length(maintenance_message_en) <= 240
  ),
  constraint app_remote_config_maintenance_ar_length check (
    char_length(maintenance_message_ar) <= 240
  ),
  constraint app_remote_config_announcement_en_length check (
    char_length(announcement_en) <= 240
  ),
  constraint app_remote_config_announcement_ar_length check (
    char_length(announcement_ar) <= 240
  ),
  constraint app_remote_config_promo_title_en_length check (
    char_length(promo_title_en) <= 80
  ),
  constraint app_remote_config_promo_title_ar_length check (
    char_length(promo_title_ar) <= 80
  ),
  constraint app_remote_config_promo_body_en_length check (
    char_length(promo_body_en) <= 240
  ),
  constraint app_remote_config_promo_body_ar_length check (
    char_length(promo_body_ar) <= 240
  )
);

insert into public.app_remote_config (id) values (true);

alter table public.app_remote_config enable row level security;

revoke all on public.app_remote_config from public, anon, authenticated, service_role;
grant select on public.app_remote_config to anon, authenticated;

create policy "anyone reads remote config"
  on public.app_remote_config
  for select
  to anon, authenticated
  using (true);

create function public.admin_set_remote_config(
  p_maintenance boolean,
  p_maintenance_en text,
  p_maintenance_ar text,
  p_announcement_en text,
  p_announcement_ar text,
  p_promo_title_en text,
  p_promo_title_ar text,
  p_promo_body_en text,
  p_promo_body_ar text,
  p_hidden_category_slugs text[],
  p_hidden_sections text[],
  p_disabled_features text[],
  p_ios_disabled_features text[],
  p_android_disabled_features text[]
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.assert_admin();

  update public.app_remote_config
    set maintenance = coalesce(p_maintenance, false),
        maintenance_message_en = left(btrim(coalesce(p_maintenance_en, '')), 240),
        maintenance_message_ar = left(btrim(coalesce(p_maintenance_ar, '')), 240),
        announcement_en = left(btrim(coalesce(p_announcement_en, '')), 240),
        announcement_ar = left(btrim(coalesce(p_announcement_ar, '')), 240),
        promo_title_en = left(btrim(coalesce(p_promo_title_en, '')), 80),
        promo_title_ar = left(btrim(coalesce(p_promo_title_ar, '')), 80),
        promo_body_en = left(btrim(coalesce(p_promo_body_en, '')), 240),
        promo_body_ar = left(btrim(coalesce(p_promo_body_ar, '')), 240),
        hidden_category_slugs = coalesce(p_hidden_category_slugs, '{}'),
        hidden_sections = coalesce(p_hidden_sections, '{}'),
        disabled_features = coalesce(p_disabled_features, '{}'),
        ios_disabled_features = coalesce(p_ios_disabled_features, '{}'),
        android_disabled_features = coalesce(p_android_disabled_features, '{}'),
        updated_at = now()
  where id;
  if not found then
    insert into public.app_remote_config (id) values (true);
  end if;

  perform private.log_admin_action(
    'remote_config_updated',
    'app_remote_config',
    null,
    jsonb_build_object('maintenance', coalesce(p_maintenance, false))
  );
end
$$;

revoke all on function public.admin_set_remote_config(
  boolean, text, text, text, text, text, text, text, text,
  text[], text[], text[], text[], text[]
) from public, anon, authenticated, service_role;

grant execute on function public.admin_set_remote_config(
  boolean, text, text, text, text, text, text, text, text,
  text[], text[], text[], text[], text[]
) to authenticated;
