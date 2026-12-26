-- The result of a match stays once a tip was won or lost by it.
-- Contract is verified by supabase/sql_checks/ticket_settlement_checks.sql.
--
-- Every download overwrites the stored match. A source that takes a result back
-- would remove it from closed tickets and challenges, although they stay closed.
-- A corrected result still replaces the old one.

create function public.keep_decided_result()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if exists (select 1 from public.ticket_tips
              where fixture_id = old.id and status in ('won', 'lost'))
     or exists (select 1 from public.challenge_fixtures
                 where fixture_id = old.id and result in ('home', 'draw', 'away')) then
    new.home_goals := old.home_goals;
    new.away_goals := old.away_goals;
  end if;
  return new;
end;
$$;

revoke all on function public.keep_decided_result()
  from public, anon, authenticated, service_role;

create trigger fixtures_keep_decided_result
  before update on public.fixtures
  for each row
  when (old.home_goals is not null and new.home_goals is null)
  execute function public.keep_decided_result();

-- Until now only the undecided rows had an index by match.
create index challenge_fixtures_fixture_idx on public.challenge_fixtures (fixture_id);
