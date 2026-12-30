-- Whoever wrote into the team chat sees how many of the others have read it.
-- Friends need nothing new: both sides already read messages.read_at.

-- New: read_by, only for the caller's own messages. A number, not who they are.
create or replace function public.get_team_messages(p_limit integer default 50, p_before bigint default null)
returns setof jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := public.team_caller();
begin
  return query
    select jsonb_build_object(
             'id', x.id,
             'seq', x.seq,
             'kind', x.kind,
             'created_at', x.created_at,
             'user_id', x.user_id,
             'nickname', p.nickname,
             'avatar_key', p.avatar_key,
             'is_me', coalesce(x.user_id = v_user_id, false),
             'content', x.content,
             'is_deleted', x.deleted_at is not null,
             -- Whoever joined later does not see the message, and a blocked pair
             -- does not see each other.
             'read_by', case when x.user_id = v_user_id and x.kind = 'user' and x.deleted_at is null then (
               select count(*)
                 from public.team_members m
                 join public.public_profiles r on r.id = m.user_id
                where m.team_id = x.team_id and m.left_at is null and m.user_id <> v_user_id
                  and m.joined_at <= x.created_at and m.chat_read_seq >= x.seq) end,
             'data', case
               when x.kind in ('round', 'result') then (
                 select public.team_match_result(m, x.team_id)
                   from public.team_match_sides s
                   join public.team_matches m on m.id = s.match_id
                  where s.round_id = x.round_id and s.team_id = x.team_id)
               when x.kind = 'match' then (
                 select jsonb_build_object(
                          'home_team', f.home_team,
                          'away_team', f.away_team,
                          'home_goals', f.home_goals,
                          'away_goals', f.away_goals,
                          'result', rf.result,
                          'hits', (
                            select coalesce(jsonb_agg(h.nickname order by h.nickname), '[]'::jsonb)
                              from public.team_entries e
                              join public.team_tips t on t.round_id = e.round_id and t.user_id = e.user_id
                              join public.public_profiles h on h.id = e.user_id
                             where e.round_id = x.round_id and e.team_id = x.team_id
                               and t.fixture_id = x.fixture_id and t.outcome = rf.result))
                   from public.team_round_fixtures rf
                   join public.fixtures f on f.id = rf.fixture_id
                  where rf.round_id = x.round_id and rf.fixture_id = x.fixture_id)
               when x.other_team_id is not null then (
                 select jsonb_build_object('team_name', t.name)
                   from public.teams t where t.id = x.other_team_id) end)
      from public.visible_team_messages() x
      left join public.public_profiles p on p.id = x.user_id
     where p_before is null or x.seq < p_before
     order by x.seq desc
     limit least(greatest(coalesce(p_limit, 50), 1), 100);
end;
$$;
