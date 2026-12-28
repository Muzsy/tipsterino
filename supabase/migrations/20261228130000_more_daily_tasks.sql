-- Fifteen daily tasks instead of five, so that a task returns every fourth or
-- fifth day. See docs/core_logic/xp_and_tasks.md.
insert into public.tasks
  (code, period, metric, outcome, min_odds, min_goals, target, xp, requires_setting, title_hu, title_en) values
  ('daily_leagues', 'day', 'leagues', null, null, null, 2, 10, null,
   'Tippelj két különböző bajnokságra', 'Tip on two different leagues'),
  ('daily_away_tips', 'day', 'matches', 'away', null, null, 2, 15, null,
   'Tippelj két vendéggyőzelemre', 'Tip on two away wins'),
  ('daily_long_odds_tip', 'day', 'matches', null, 3, null, 1, 15, null,
   'Tippelj egy legalább 3,00-s oddsú kimenetelre', 'Tip on an outcome with odds of at least 3.00'),
  ('daily_home_hit', 'day', 'hits', 'home', null, null, 1, 20, null,
   'Találj el egy mai hazai győzelmet', 'Get a home win right today'),
  ('daily_draw_hit', 'day', 'hits', 'draw', null, null, 1, 35, null,
   'Találj el egy mai döntetlent', 'Get a draw right today'),
  ('daily_two_hits', 'day', 'hits', null, null, null, 2, 30, null,
   'Találj el két mai meccset', 'Get two of today''s matches right'),
  ('daily_long_odds_hit', 'day', 'hits', null, 2.5, null, 1, 35, null,
   'Találj el ma egy legalább 2,50-es oddsú tippet', 'Get a tip with odds of at least 2.50 right today'),
  ('daily_goals_hit', 'day', 'hits', null, null, 3, 1, 25, null,
   'Találj el egy mai meccset, amelyen legalább három gól esik',
   'Get a match with at least three goals right today'),
  ('daily_question_answer', 'day', 'question_answers', null, null, null, 1, 10, 'daily_question_enabled',
   'Válaszolj a napi kérdésre', 'Answer the daily question'),
  ('daily_question_hit', 'day', 'question_hits', null, null, null, 1, 20, 'daily_question_enabled',
   'Válaszolj helyesen a napi kérdésre', 'Get the daily question right');
