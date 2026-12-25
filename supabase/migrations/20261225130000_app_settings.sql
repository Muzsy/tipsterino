-- Migration 20261225130000: server-side store for adjustable amounts and limits
--
-- Bonus amounts stay in reward_definitions; every other limit lives in
-- app_settings. The app reads both through get_app_settings().

CREATE TABLE public.app_settings (
  key text PRIMARY KEY CHECK (key ~ '^[a-z0-9_]{3,40}$'),
  value integer NOT NULL,
  min_value integer NOT NULL DEFAULT 0 CHECK (min_value >= 0),
  max_value integer NOT NULL,
  description text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT app_settings_value_in_range CHECK (value BETWEEN min_value AND max_value)
);

CREATE TABLE public.app_settings_log (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  source_table text NOT NULL,
  setting text NOT NULL,
  field text NOT NULL,
  old_value text,
  new_value text,
  changed_by text NOT NULL,
  changed_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.app_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.app_settings_log ENABLE ROW LEVEL SECURITY;

-- Only the database owner (Supabase dashboard) can change settings.
REVOKE ALL ON TABLE public.app_settings, public.app_settings_log
  FROM PUBLIC, anon, authenticated, service_role;
GRANT SELECT ON TABLE public.app_settings, public.app_settings_log TO service_role;

CREATE TRIGGER app_settings_set_updated_at
  BEFORE UPDATE ON public.app_settings
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

INSERT INTO public.app_settings (key, value, min_value, max_value, description) VALUES
  ('stake_min', 10, 1, 1000000, 'Legkisebb tét (TippCoin)'),
  ('stake_max', 500, 1, 1000000, 'Legnagyobb tét (TippCoin)'),
  ('payout_max', 100000, 1, 100000000, 'Legnagyobb nyeremény szelvényenként (TippCoin)'),
  ('ticket_max_tips', 12, 1, 50, 'Tippek száma szelvényenként'),
  ('bet_close_minutes', 2, 0, 1440, 'Fogadás zárása a kezdés előtt (perc)'),
  ('odds_stale_hours', 6, 1, 168, 'Odds elavulása (óra)'),
  ('postponed_wait_hours', 48, 1, 720, 'Várakozás elhalasztott meccsre (óra)'),
  ('leaderboard_min_tickets', 3, 1, 1000, 'Ranglistához szükséges lezárt szelvények száma'),
  ('forum_topics_per_day', 5, 0, 1000, 'Fórum: új téma naponta'),
  ('forum_posts_per_minute', 5, 1, 1000, 'Fórum: hozzászólás percenként'),
  ('forum_edit_minutes', 15, 0, 10080, 'Fórum: szerkesztési idő (perc)'),
  ('forum_hide_reports', 3, 1, 1000, 'Fórum: elrejtéshez szükséges jelentések száma');

-- Rules between settings. Runs per statement, so related values can be changed
-- together in one UPDATE.
CREATE FUNCTION public.check_app_settings_consistency()
  RETURNS trigger
  LANGUAGE plpgsql
  SET search_path = ''
AS $$
DECLARE
  v_stake_min integer := (SELECT value FROM public.app_settings WHERE key = 'stake_min');
  v_stake_max integer := (SELECT value FROM public.app_settings WHERE key = 'stake_max');
  v_payout_max integer := (SELECT value FROM public.app_settings WHERE key = 'payout_max');
BEGIN
  IF v_stake_min > v_stake_max THEN
    RAISE EXCEPTION 'stake_min (%) must not exceed stake_max (%)', v_stake_min, v_stake_max
      USING ERRCODE = 'check_violation';
  END IF;
  IF v_stake_max > v_payout_max THEN
    RAISE EXCEPTION 'stake_max (%) must not exceed payout_max (%)', v_stake_max, v_payout_max
      USING ERRCODE = 'check_violation';
  END IF;
  RETURN NULL;
END;
$$;

CREATE TRIGGER app_settings_consistency
  AFTER INSERT OR UPDATE ON public.app_settings
  FOR EACH STATEMENT EXECUTE FUNCTION public.check_app_settings_consistency();

-- One log row per changed field. Dashboard changes run as the shared "postgres"
-- user, so changed_by names a person only when a signed-in user is known.
CREATE FUNCTION public.log_setting_change()
  RETURNS trigger
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path = ''
AS $$
DECLARE
  v_old jsonb := CASE WHEN TG_OP <> 'INSERT' THEN to_jsonb(OLD) END;
  v_new jsonb := CASE WHEN TG_OP <> 'DELETE' THEN to_jsonb(NEW) END;
  v_any jsonb := coalesce(v_new, v_old);
BEGIN
  INSERT INTO public.app_settings_log
    (source_table, setting, field, old_value, new_value, changed_by)
  SELECT TG_TABLE_NAME,
         coalesce(v_any ->> 'key', v_any ->> 'code'),
         field,
         v_old ->> field,
         v_new ->> field,
         coalesce(auth.uid()::text, session_user)
    FROM jsonb_object_keys(v_any) AS field
   WHERE field NOT IN ('created_at', 'updated_at')
     AND v_old ->> field IS DISTINCT FROM v_new ->> field;
  RETURN NULL;
END;
$$;

CREATE TRIGGER app_settings_log_change
  AFTER INSERT OR UPDATE OR DELETE ON public.app_settings
  FOR EACH ROW EXECUTE FUNCTION public.log_setting_change();

CREATE TRIGGER reward_definitions_log_change
  AFTER INSERT OR UPDATE OR DELETE ON public.reward_definitions
  FOR EACH ROW EXECUTE FUNCTION public.log_setting_change();

CREATE FUNCTION public.reject_log_rewrite()
  RETURNS trigger
  LANGUAGE plpgsql
  SET search_path = ''
AS $$
BEGIN
  RAISE EXCEPTION '% is append-only', TG_TABLE_NAME
    USING ERRCODE = 'insufficient_privilege';
END;
$$;

CREATE TRIGGER app_settings_log_append_only
  BEFORE UPDATE OR DELETE ON public.app_settings_log
  FOR EACH ROW EXECUTE FUNCTION public.reject_log_rewrite();

-- Server-side reader: a missing setting must stop the caller, not turn into NULL.
CREATE FUNCTION public.app_setting(p_key text)
  RETURNS integer
  LANGUAGE plpgsql
  STABLE
  SECURITY DEFINER
  SET search_path = ''
AS $$
DECLARE
  v_value integer;
BEGIN
  SELECT value INTO v_value FROM public.app_settings WHERE key = p_key;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'unknown app setting: %', p_key USING ERRCODE = 'no_data_found';
  END IF;
  RETURN v_value;
END;
$$;

-- App-side reader. Guests need the betting limits too, so anon can call it.
CREATE FUNCTION public.get_app_settings()
  RETURNS jsonb
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path = ''
AS $$
  SELECT coalesce((SELECT jsonb_object_agg(key, value) FROM public.app_settings), '{}'::jsonb)
      || coalesce((
           SELECT jsonb_object_agg(code || '_amount', CASE WHEN enabled THEN amount ELSE 0 END)
             FROM public.reward_definitions
            WHERE code IN ('signup_bonus', 'daily_bonus')
         ), '{}'::jsonb);
$$;

REVOKE ALL ON FUNCTION public.check_app_settings_consistency() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.log_setting_change() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.reject_log_rewrite() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.app_setting(text) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.app_setting(text) TO service_role;
REVOKE ALL ON FUNCTION public.get_app_settings() FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_app_settings() TO anon, authenticated, service_role;

-- Approved starting amount; later changes are made on the dashboard and logged.
UPDATE public.reward_definitions SET amount = 500 WHERE code = 'signup_bonus';
