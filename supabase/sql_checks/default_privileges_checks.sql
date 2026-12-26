-- New objects in "public" must stay closed to the API roles until a migration
-- grants access. See 20261226160000_explicit_api_grants.sql.
BEGIN;

CREATE TABLE public.default_privileges_probe (id bigserial PRIMARY KEY);

DO $$
DECLARE
  v_role text;
BEGIN
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated', 'service_role'] LOOP
    IF has_table_privilege(v_role, 'public.default_privileges_probe', 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE') THEN
      RAISE EXCEPTION '% can access a new table without a grant', v_role;
    END IF;
    IF has_sequence_privilege(v_role, 'public.default_privileges_probe_id_seq', 'USAGE, SELECT, UPDATE') THEN
      RAISE EXCEPTION '% can access a new sequence without a grant', v_role;
    END IF;
  END LOOP;
END;
$$;

ROLLBACK;
