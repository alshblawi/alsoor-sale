-- Sample generation is retired. The function remains only so an old client
-- receives a refusal instead of creating rows. Existing simulated rows are
-- removed through private.purge_listing, one verified simulated id at a time.

drop function if exists private.fill_simulated_batches(uuid, integer);
drop procedure if exists private.fill_simulated_batches(uuid, integer);

create or replace function public.admin_generate_simulated_listings(p_category text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
begin
  raise exception 'generation_disabled' using errcode = '42501';
end
$$;

revoke all on function public.admin_generate_simulated_listings(text)
  from public, anon, authenticated;
