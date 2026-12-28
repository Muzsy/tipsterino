-- The leagues marked with a star belong to the account, so every device of the
-- user shows the same ones first.
-- Contract is verified by supabase/sql_checks/own_leagues_on_account_checks.sql.

-- Null until the user chooses. No reference to leagues: a league that is gone is
-- skipped by the app.
alter table public.profiles
  add column own_leagues integer[]
    constraint profiles_own_leagues_format check (
      cardinality(own_leagues) <= 200
      and coalesce(array_ndims(own_leagues), 1) = 1
      and array_position(own_leagues, null) is null
    );

comment on column public.profiles.own_leagues is
  'Ids of the leagues the user marked with a star, null until chosen. Not public.';

-- Row level security limits it to the own row.
grant update (own_leagues) on table public.profiles to authenticated;
