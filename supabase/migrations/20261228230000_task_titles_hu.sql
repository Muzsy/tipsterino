-- Hungarian titles of tasks that read more naturally. The tasks themselves and
-- the English titles are unchanged. See docs/core_logic/xp_and_tasks.md.
update public.tasks t
   set title_hu = n.title_hu
  from (values
    ('daily_leagues', 'Tippelj két különböző bajnokság meccseire'),
    ('weekly_leagues', 'Tippelj négy különböző bajnokság meccseire a héten'),
    ('weekly_comeback', 'Találj el egy meccset, amelyen a félidőben vezető csapat végül nem nyer'),
    ('daily_long_odds_tip', 'Tippelj egy legalább 3,00-s oddsra'),
    ('daily_long_odds_hit', 'Találj el ma egy meccset legalább 2,50-es oddsszal'),
    ('weekly_long_odds_hit', 'Találj el egy meccset legalább 3,00-s oddsszal a héten')
  ) as n (code, title_hu)
 where t.code = n.code;

update public.first_steps
   set title_hu = 'Játssz le egy kihívást egy barátoddal'
 where code = 'challenge';
