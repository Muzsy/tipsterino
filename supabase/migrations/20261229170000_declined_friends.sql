-- The friends whom the caller cannot challenge again on the Hungarian day, because
-- they declined as often as `challenge_declines_per_friend` allows. Lets the app say
-- it before a friend is chosen; create_challenge still decides with the same rule.
-- Contract is verified by supabase/sql_checks/challenges_checks.sql.
create function public.get_friends_declined_today()
returns uuid[]
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  return array(
    select p.user_id
      from public.challenges c
      join public.challenge_participants p on p.challenge_id = c.id and p.user_id <> c.created_by
     where c.created_by = auth.uid() and c.status = 'declined'
       and c.created_at > now() - interval '2 days'
       and public.game_day(c.created_at) = public.game_day(now())
     group by p.user_id
    having count(*) >= public.app_setting('challenge_declines_per_friend'));
end;
$$;

revoke all on function public.get_friends_declined_today() from public, anon, authenticated, service_role;
grant execute on function public.get_friends_declined_today() to authenticated;
