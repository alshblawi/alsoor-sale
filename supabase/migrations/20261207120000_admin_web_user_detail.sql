create or replace function public.admin_web_user_detail(p_user_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  account jsonb;
begin
  perform private.assert_admin();

  select to_jsonb(profile) into account
  from (
    select p.id, p.display_name, p.username, p.user_number, p.account_type,
      p.status, p.is_verified, u.email, u.phone, u.created_at, u.last_sign_in_at
    from public.profiles p
    join auth.users u on u.id = p.id
    where p.id = p_user_id
  ) profile;

  if account is null then
    return null;
  end if;

  return jsonb_build_object(
    'account', account,
    'listings', coalesce((
      select jsonb_agg(to_jsonb(item) order by item.created_at desc, item.id)
      from (
        select id, title, status, price_kwd, created_at
        from public.listings where owner_id = p_user_id
      ) item
    ), '[]'::jsonb),
    'payments', coalesce((
      select jsonb_agg(to_jsonb(item) order by item.created_at desc, item.id)
      from (
        select p.id, p.provider, p.environment, p.days, p.transaction_id,
          p.created_at, l.title as listing_title
        from public.listing_pin_purchases p
        join public.listings l on l.id = p.listing_id
        where p.owner_id = p_user_id
      ) item
    ), '[]'::jsonb),
    'reports', coalesce((
      select jsonb_agg(to_jsonb(item) order by item.created_at desc, item.id)
      from (
        select id, target_type::text as target, reason::text, details, status::text, created_at
        from public.reports where reporter_id = p_user_id
        union all
        select id, 'store', reason, details, status::text, created_at
        from public.store_reports where reporter_id = p_user_id
      ) item
    ), '[]'::jsonb)
  );
end
$$;

revoke all on function public.admin_web_user_detail(uuid) from public, anon, authenticated;
grant execute on function public.admin_web_user_detail(uuid) to authenticated;

create or replace function public.admin_web_payments(p_id uuid default null)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.assert_admin();
  return (
    select jsonb_build_object('count', count(*), 'records', coalesce(
      jsonb_agg(to_jsonb(payment) order by payment.created_at desc, payment.id), '[]'::jsonb))
    from (
      select p.id, p.owner_id, p.listing_id, p.product_id, p.transaction_id,
        p.environment, p.provider, p.days, p.created_at,
        l.title as listing_title, pr.display_name, pr.user_number,
        case when p_id is not null then u.email end as email,
        case when p_id is not null then u.phone end as phone
      from public.listing_pin_purchases p
      join public.listings l on l.id = p.listing_id
      left join public.profiles pr on pr.id = p.owner_id
      left join auth.users u on u.id = p.owner_id
      where p_id is null or p.id = p_id
    ) payment
  );
end
$$;

revoke all on function public.admin_web_payments(uuid) from public, anon, authenticated;
grant execute on function public.admin_web_payments(uuid) to authenticated;

select cron.schedule(
  'alsoor-expire-banners',
  '* * * * *',
  $job$do $expire$
  begin
    if exists (select 1 from public.banners where is_active and ends_at <= now()) then
      update public.banners set is_active = false where is_active and ends_at <= now();
    end if;
  end;
  $expire$$job$
);
