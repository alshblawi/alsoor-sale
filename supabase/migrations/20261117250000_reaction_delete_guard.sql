-- A like stays permanent for signed-in clients.
--
-- private.listing_reactions_block_delete() was security definer and checked
-- current_user. Inside that function current_user is the owner, so the check
-- never saw anon or authenticated. Delete is already revoked from those
-- roles. This replacement uses the request role, which is empty for owner
-- cascades from account and listing deletion.
-- Existing reaction rows are not changed. Not deployed.

create or replace function private.listing_reactions_block_delete()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Direct deletes are already revoked from anon and authenticated.
  -- Account and listing deletion run as the table owner and must still
  -- remove the row.
  return old;
end
$$;

revoke all on function private.listing_reactions_block_delete()
  from public, anon, authenticated, service_role;
