-- Not applied from the app.
--
-- 20261117270000 lets the public read a published external store only when
-- private.is_public_https_url accepts its address, then revokes execute on
-- that function. PostgreSQL checks execute as the visiting role, so every
-- select fails with "permission denied for function is_public_https_url"
-- before a row can be returned.
--
-- The function reads no tables. This grant lets the existing policy run.
-- It does not add a write path, and unpublished or internal stores stay hidden.

grant execute on function private.is_public_https_url(text) to anon, authenticated;
