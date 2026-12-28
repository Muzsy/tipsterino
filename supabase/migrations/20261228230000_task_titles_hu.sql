-- Hungarian titles of tasks that read more naturally. The tasks themselves and
-- the English titles are unchanged. See docs/core_logic/xp_and_tasks.md.
update public.tasks t
   set title_hu = n.title_hu
  from (values
    ('daily_leagues', 'Tippelj két különböző bajnokság meccseire'),
    ('weekly_leagues', 'Tippelj négy különböző bajnokság meccseire a héten'),
    ('weekly_comeback', 'Találj el egy meccset, amelyen a félidőben vezető csapat végül nem nyer')
  ) as n (code, title_hu)
 where t.code = n.code;

update public.first_steps
   set title_hu = 'Játssz le egy kihívást egy barátoddal'
 where code = 'challenge';
