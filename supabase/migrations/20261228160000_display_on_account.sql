-- The look and the language belong to the account, so every device of the user
-- shows the same. Light or dark mode stays on the device.
-- Contract is verified by supabase/sql_checks/display_on_account_checks.sql.

-- Null until the user chooses. Only the form is checked: a new look or language
-- needs no migration, and the app skips a value it does not know.
alter table public.profiles
  add column display_look text
    constraint profiles_display_look_format check (display_look ~ '^[A-Za-z_]{1,40}$'),
  add column display_locale text
    constraint profiles_display_locale_format check (display_locale ~ '^([a-z]{2}|system)$');

comment on column public.profiles.display_look is
  'Look of the app (AppLook), null until chosen. Not public.';
comment on column public.profiles.display_locale is
  'Language of the app, system = the language of each device, null until chosen. Not public.';

-- Row level security limits it to the own row.
grant update (display_look, display_locale) on table public.profiles to authenticated;
