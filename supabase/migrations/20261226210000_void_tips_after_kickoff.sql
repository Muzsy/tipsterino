-- A match can be brought forward, and we learn it only at the next download. A
-- tip submitted after the real kickoff must not win or lose.
-- Contract is verified by supabase/sql_checks/ticket_settlement_checks.sql.

create or replace function public.tip_result(
  p_tip public.ticket_tips,
  p_fixture public.fixtures,
  p_wait_hours integer
)
returns text
language sql
stable
set search_path = ''
as $$
  select case
    -- Cancelled, technical loss, walkover: not decided on the pitch.
    when p_fixture.status in ('CANC', 'AWD', 'WO') then 'void'
    when p_fixture.status in ('FT', 'AET', 'PEN')
      and p_fixture.home_goals is not null
      and p_fixture.kickoff_at < d.deadline
      then case
        -- Decided only now, at the end of the match: until then the source may
        -- still correct the kickoff, but a closed tip never opens again.
        when p_fixture.kickoff_at <= (
          select k.created_at from public.tickets k where k.id = p_tip.ticket_id)
        then 'void'
        when p_tip.outcome = case sign(p_fixture.home_goals - p_fixture.away_goals)
          when 1 then 'home' when 0 then 'draw' else 'away' end
        then 'won' else 'lost'
      end
    -- Void only if the source still had no result after the deadline. An outage
    -- of the source must not void anything.
    when p_fixture.synced_at >= d.deadline then 'void'
  end
  from (select p_tip.original_kickoff_at + make_interval(hours => p_wait_hours)) as d(deadline);
$$;
