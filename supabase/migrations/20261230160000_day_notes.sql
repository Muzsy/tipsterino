-- A short line on the home page on some days of the year. The lines are entered
-- on the server only and do not belong in this public repository. Contract is
-- verified by supabase/sql_checks/surprises_checks.sql.

create table public.day_notes (
  -- Month and day, such as 01-31. The same in every year.
  day text not null check (day ~ '^(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])$'),
  locale text not null check (locale ~ '^[a-z]{2}$'),
  body text not null check (length(body) between 1 and 80),
  primary key (day, locale)
);

alter table public.day_notes enable row level security;
revoke all on table public.day_notes from public, anon, authenticated, service_role;

-- The line of a day, in English when there is none in the language of the
-- player. Null on the other days, and for a day that is not today in any time
-- zone, so that the lines cannot be listed ahead.
create function public.get_day_note(p_day date, p_locale text)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null
     or p_day is null
     or p_day not between ((now() at time zone 'utc') - interval '12 hours')::date
                      and ((now() at time zone 'utc') + interval '14 hours')::date
     or not public.setting_on_for('surprises_enabled', auth.uid()) then
    return null;
  end if;
  return (
    select n.body
      from public.day_notes n
     where n.day = to_char(p_day, 'MM-DD')
       and n.locale in (p_locale, 'en')
     order by n.locale = p_locale desc
     limit 1
  );
end;
$$;

revoke all on function public.get_day_note(date, text) from public, anon, authenticated, service_role;
grant execute on function public.get_day_note(date, text) to authenticated;
