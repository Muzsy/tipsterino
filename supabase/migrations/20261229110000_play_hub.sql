-- The Play tab becomes the centre of the games: what waits, what runs, the tasks.
-- The tasks say what they count, so that the app can open the place for it.
-- See docs/core_logic/play_tab.md.
insert into public.app_settings (key, value, min_value, max_value, description, tester_mode) values
  ('play_hub_enabled', 0, 0, 2,
   'A Játék fül a játékok központja, a kezdőlapon csak a teendő játék látszik (0 = ki, 1 = be, 2 = csak a tesztelőknek)', true);

create or replace function public.get_tasks()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_xp bigint;
  v_level integer;
  v_tasks jsonb;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;

  -- So that a ticket submitted just now shows at once.
  perform public.open_task_rounds();
  perform public.award_tasks(v_user_id);
  perform public.award_first_steps(v_user_id);

  v_xp := public.total_xp(v_user_id);
  v_level := public.xp_level(v_xp);

  select coalesce(jsonb_agg(
           jsonb_build_object(
             'id', r.id,
             'period', t.period,
             'metric', t.metric,
             'is_shared', t.is_shared,
             'title_hu', t.title_hu,
             'title_en', t.title_en,
             'progress', case when x.id is null then least(coalesce(p.progress, 0), t.target)
                              else t.target end,
             'target', t.target,
             'xp', coalesce(x.amount, t.xp),
             'completed', x.id is not null,
             'ends_at', r.ends_at
           )
           order by t.period, r.id
         ), '[]'::jsonb)
    into v_tasks
    from public.task_rounds r
    join public.tasks t on t.code = r.task_code and t.is_enabled
    left join lateral public.task_progress(t, r.starts_at, r.ends_at, v_user_id) p on true
    left join public.xp_ledger x
      on x.user_id = v_user_id and x.source = 'task' and x.reference_id = r.id::text
   where r.starts_at <= now() and r.ends_at > now();

  return jsonb_build_object(
    'xp', v_xp,
    'level', v_level,
    'level_xp', public.xp_for_level(v_level),
    'next_level_xp', public.xp_for_level(v_level + 1),
    'tasks', v_tasks,
    'first_steps', public.first_steps_to_json(v_user_id)
  );
end;
$$;
