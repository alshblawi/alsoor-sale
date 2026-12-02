-- Sample listings are not genuine offers. Fraud checks stay in force for
-- member listings, and sample rows are excluded from the creation-burst count
-- so generating them does not flag the administrator's real advertisements.

create or replace function private.run_listing_fraud_checks(
  p_listing public.listings,
  p_is_insert boolean
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_listing.listing_origin = 'simulated' then
    return;
  end if;

  if (p_listing.title || ' ' || p_listing.description) ~* '(https?://|www\.)' then
    perform private.flag_listing(p_listing.id, 'system', 'external_link', 20);
  end if;

  if exists (
    select 1 from public.listings other
    where other.content_fingerprint = p_listing.content_fingerprint
      and other.owner_id <> p_listing.owner_id
      and other.id <> p_listing.id
      and (p_listing.company_id is null or other.company_id is distinct from p_listing.company_id)
      and other.status in ('active', 'reserved', 'draft')
      and other.created_at > now() - interval '30 days'
      and other.listing_origin is distinct from 'simulated'
  ) then
    perform private.flag_listing(p_listing.id, 'system', 'cross_account_duplicate', 40);
  end if;

  if p_is_insert and (
    select count(*) from public.listings other
    where other.owner_id = p_listing.owner_id
      and other.created_at > now() - interval '1 hour'
      and other.listing_origin is distinct from 'simulated'
  ) > 10 then
    perform private.flag_listing(p_listing.id, 'system', 'creation_burst', 30);
  end if;
end
$$;

revoke all on function private.run_listing_fraud_checks(public.listings, boolean)
  from public, anon, authenticated;
