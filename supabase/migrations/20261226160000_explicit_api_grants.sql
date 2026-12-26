-- New self-hosted Supabase installations no longer open new objects in "public"
-- to the API roles, the local stack still does. Close them everywhere, so that a
-- migration with a missing grant fails in the tests and not on the server.
-- Existing objects keep their grants. New functions stay executable through the
-- built-in grant to PUBLIC, so they still need their own revoke.
alter default privileges for role postgres in schema public
  revoke all on tables from anon, authenticated, service_role;
alter default privileges for role postgres in schema public
  revoke all on sequences from anon, authenticated, service_role;
alter default privileges for role postgres in schema public
  revoke all on functions from anon, authenticated, service_role;
