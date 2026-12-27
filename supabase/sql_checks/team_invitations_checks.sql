\echo 'team invitations checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('da000000-0000-0000-0000-00000000000' || p_key)::uuid;
$$;
CREATE FUNCTION pg_temp.expect(p_name text, p_actual text, p_expected text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF p_actual IS DISTINCT FROM p_expected THEN
    RAISE EXCEPTION '%: expected %, got %', p_name, p_expected, p_actual;
  END IF;
END $$;
-- Runs a query as a signed-in user.
CREATE FUNCTION pg_temp.run(p_key text, p_sql text) RETURNS jsonb LANGUAGE plpgsql AS $$
DECLARE v_answer jsonb;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid(p_key)::text, true);
  SET LOCAL ROLE authenticated;
  EXECUTE 'SELECT to_jsonb((' || p_sql || '))' INTO v_answer;
  RESET ROLE;
  RETURN v_answer;
END $$;
CREATE FUNCTION pg_temp.invite(p_key text, p_friend text) RETURNS text LANGUAGE sql AS $$
  SELECT coalesce(a ->> 'reason', a ->> 'status')
    FROM pg_temp.run(p_key, format('public.invite_to_team(%L)', pg_temp.uid(p_friend))) a;
$$;
-- The states of the friends: "b free, c invited".
CREATE FUNCTION pg_temp.friends(p_key text) RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.run(p_key, $q$SELECT string_agg(right(f ->> 'nickname', 1) || ' ' || (f ->> 'state'), ', ')
                                 FROM public.list_team_invitees() f$q$) #>> '{}';
$$;
-- The teams the user is invited to, with the inviter: "Kispad a".
CREATE FUNCTION pg_temp.invited(p_key text) RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.run(p_key, $q$SELECT string_agg((i ->> 'team_name') || ' ' || right(i ->> 'nickname', 1), ', ' ORDER BY i ->> 'team_name')
                                 FROM public.list_team_invitations() i$q$) #>> '{}';
$$;
CREATE FUNCTION pg_temp.answer(p_key text, p_team text, p_accept boolean, p_invitee text DEFAULT NULL) RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.run(p_key, format('public.answer_team_invitation(%L, %L)', (
    SELECT i.id FROM public.team_invitations i JOIN public.teams t ON t.id = i.team_id
     WHERE t.name = p_team AND i.invitee_id = pg_temp.uid(coalesce(p_invitee, p_key))), p_accept)) #>> '{}';
$$;
CREATE FUNCTION pg_temp.search(p_key text, p_search text) RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.run(p_key, format($q$SELECT string_agg(right(f ->> 'nickname', 1) || ' ' || (f ->> 'state'), ', ')
                                        FROM public.list_team_invitees(%L) f$q$, p_search)) #>> '{}';
$$;
CREATE FUNCTION pg_temp.befriend(p_a text, p_b text) RETURNS void LANGUAGE sql AS $$
  INSERT INTO public.friends (user_id, friend_id, status) VALUES (pg_temp.uid(p_a), pg_temp.uid(p_b), 'accepted');
$$;

INSERT INTO auth.users (id, email_confirmed_at, raw_user_meta_data)
SELECT pg_temp.uid(key), now(), jsonb_build_object(
         'nickname', 'invited_test_' || key, 'avatar_key', 'default',
         'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b', 'c', 'd', 'e', 'f']) AS key;

-- ---------------------------------------------------------------------------
-- Privileges
-- ---------------------------------------------------------------------------
DO $$
DECLARE v_function regprocedure;
BEGIN
  IF has_table_privilege('authenticated', 'public.team_invitations', 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE')
     OR has_any_column_privilege('anon', 'public.team_invitations', 'SELECT')
     OR has_column_privilege('authenticated', 'public.team_invitations', 'team_id', 'SELECT')
     OR has_column_privilege('authenticated', 'public.team_invitations', 'declined_at', 'SELECT') THEN
    RAISE EXCEPTION 'too much of the table can be read';
  END IF;
  FOREACH v_function IN ARRAY ARRAY[
    'public.can_invite_to_team(public.team_members, uuid)', 'public.open_team_invitations(uuid)',
    'public.team_invite_state(public.team_members, uuid)', 'public.is_friend_of(uuid, uuid)',
    'public.tidy_team_invitations()', 'public.delete_old_team_invitations()']::regprocedure[] LOOP
    IF has_function_privilege('authenticated', v_function, 'EXECUTE') THEN
      RAISE EXCEPTION 'users can call %', v_function;
    END IF;
  END LOOP;
  IF has_function_privilege('anon', 'public.invite_to_team(uuid)', 'EXECUTE')
     OR has_function_privilege('anon', 'public.answer_team_invitation(uuid, boolean)', 'EXECUTE')
     OR has_function_privilege('anon', 'public.list_team_invitations()', 'EXECUTE')
     OR has_function_privilege('anon', 'public.list_team_invitees(text)', 'EXECUTE') THEN
    RAISE EXCEPTION 'guests can use the invitations';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_publication_tables
                  WHERE pubname = 'supabase_realtime' AND tablename = 'team_invitations') THEN
    RAISE EXCEPTION 'a new invitation is not signalled';
  END IF;
END;
$$;

UPDATE public.app_settings SET value = 1 WHERE key = 'teams_enabled';

DO $$
DECLARE
  v_answer jsonb;
BEGIN
  -- a and b are in Kispad, d has Iroda. c is a friend of a, b and d; e only of b.
  PERFORM pg_temp.run('a', 'public.create_team(''Kispad'')');
  PERFORM pg_temp.run('d', 'public.create_team(''Iroda'')');
  PERFORM pg_temp.befriend('a', 'b');
  PERFORM pg_temp.befriend('c', 'a');
  PERFORM pg_temp.befriend('b', 'c');
  PERFORM pg_temp.befriend('b', 'e');
  PERFORM pg_temp.befriend('d', 'c');
  PERFORM pg_temp.befriend('a', 'd');

  -- Inviting and what the friend sees.
  PERFORM pg_temp.expect('friends', pg_temp.friends('a'), 'b free, c free, d free');
  PERFORM pg_temp.expect('without a team', pg_temp.friends('c'), NULL);
  PERFORM pg_temp.expect('inviting without a team', pg_temp.invite('c', 'a'), 'no_team');
  PERFORM pg_temp.expect('oneself', pg_temp.invite('a', 'a'), 'member');
  PERFORM pg_temp.expect('nobody', pg_temp.run('a', 'public.invite_to_team(NULL)') ->> 'reason', 'unavailable');
  PERFORM pg_temp.expect('invite', pg_temp.invite('a', 'b'), 'invited');
  PERFORM pg_temp.expect('invite again', pg_temp.invite('a', 'b'), 'invited');
  PERFORM pg_temp.expect('after inviting', pg_temp.friends('a'), 'b invited, c free, d free');
  v_answer := pg_temp.run('b', 'SELECT i - ''id'' - ''created_at'' FROM public.list_team_invitations() i');
  IF v_answer IS DISTINCT FROM jsonb_build_object('user_id', pg_temp.uid('a'), 'nickname', 'invited_test_a',
       'avatar_key', 'default', 'team_name', 'Kispad', 'member_count', 1, 'max_members', 10) THEN
    RAISE EXCEPTION 'wrong invitation: %', v_answer;
  END IF;

  -- Only the invited user gets the signal and can answer.
  PERFORM pg_temp.expect('own row', pg_temp.run('b', 'SELECT count(id) FROM public.team_invitations')::text, '1');
  PERFORM pg_temp.expect('row of others', pg_temp.run('a', 'SELECT count(id) FROM public.team_invitations')::text, '0');
  PERFORM pg_temp.expect('answer of another', pg_temp.answer('c', 'Kispad', true, 'b'), 'invalid');
  PERFORM pg_temp.expect('accept', pg_temp.answer('b', 'Kispad', true), 'joined');
  PERFORM pg_temp.expect('member now', pg_temp.friends('a'), 'b member, c free, d free');
  PERFORM pg_temp.expect('nothing left', pg_temp.invited('b'), NULL);
  PERFORM pg_temp.expect('inviting a member', pg_temp.invite('a', 'b'), 'member');

  -- Another member invites too; the answer of somebody in a team.
  PERFORM pg_temp.expect('by a member', pg_temp.invite('b', 'c'), 'invited');
  PERFORM pg_temp.expect('seen by the captain', pg_temp.friends('a'), 'b member, c invited, d free');
  PERFORM pg_temp.expect('second team', pg_temp.invite('d', 'c'), 'invited');
  PERFORM pg_temp.expect('both', pg_temp.invited('c'), 'Iroda d, Kispad b');
  PERFORM pg_temp.expect('in another team is not told', pg_temp.invite('a', 'd'), 'invited');
  PERFORM pg_temp.expect('in another team', pg_temp.answer('d', 'Kispad', true), 'in_team');
  PERFORM pg_temp.expect('still there', pg_temp.invited('d'), 'Kispad a');

  -- Found by name, without being a friend.
  PERFORM pg_temp.expect('search', pg_temp.search('a', ' INVITED_test_ '), 'b member, c invited, d invited, e free, f free');
  PERFORM pg_temp.expect('exact name', pg_temp.search('a', 'invited_test_f'), 'f free');
  PERFORM pg_temp.expect('no wildcards', pg_temp.search('a', 'invited%'), NULL);
  PERFORM pg_temp.expect('too short', pg_temp.search('a', 'i'), NULL);
  PERFORM pg_temp.expect('search without a team', pg_temp.search('c', 'invited'), NULL);
  UPDATE public.app_settings SET value = 1 WHERE key = 'team_stranger_invites_per_day';
  PERFORM pg_temp.expect('stranger', pg_temp.invite('a', 'e'), 'invited');
  PERFORM pg_temp.expect('seen by the stranger', pg_temp.invited('e'), 'Kispad a');
  PERFORM pg_temp.expect('one a day', pg_temp.invite('a', 'f'), 'rate_limited');
  PERFORM pg_temp.expect('not after another was invited', pg_temp.search('a', 'test_f'), 'f free');
  DELETE FROM public.team_invitations WHERE invitee_id = pg_temp.uid('e');
  UPDATE public.app_settings SET value = 10 WHERE key = 'team_stranger_invites_per_day';

  -- Declined: no new one for a week, from nobody in the team.
  PERFORM pg_temp.expect('decline', pg_temp.answer('c', 'Kispad', false), 'declined');
  PERFORM pg_temp.expect('declined is gone', pg_temp.invited('c'), 'Iroda d');
  PERFORM pg_temp.expect('answer again', pg_temp.answer('c', 'Kispad', true), 'invalid');
  PERFORM pg_temp.expect('declined for all', pg_temp.invite('a', 'c'), 'invited');
  PERFORM pg_temp.expect('but not really', pg_temp.invited('c'), 'Iroda d');
  UPDATE public.team_invitations SET declined_at = now() - interval '8 days' WHERE declined_at IS NOT NULL;
  PERFORM pg_temp.expect('after a week', pg_temp.friends('a'), 'b member, c free, d invited');
  PERFORM pg_temp.expect('invited after a week', pg_temp.invite('a', 'c'), 'invited');
  PERFORM pg_temp.expect('open again', pg_temp.invited('c'), 'Iroda d, Kispad a');

  -- A full team.
  UPDATE public.app_settings SET value = 3 WHERE key = 'team_max_members';
  PERFORM pg_temp.expect('one more place', pg_temp.invite('b', 'e'), 'invited');
  PERFORM pg_temp.expect('the last place', pg_temp.answer('e', 'Kispad', true), 'joined');
  PERFORM pg_temp.expect('full', pg_temp.answer('c', 'Kispad', true), 'full');
  PERFORM pg_temp.befriend('a', 'f');
  PERFORM pg_temp.expect('inviting into a full team', pg_temp.invite('a', 'f'), 'full');
  UPDATE public.app_settings SET value = 10 WHERE key = 'team_max_members';

  -- Joining clears the others.
  PERFORM pg_temp.expect('accept one of two', pg_temp.answer('c', 'Iroda', true), 'joined');
  PERFORM pg_temp.expect('the other is gone', pg_temp.invited('c'), NULL);

  -- Removed: only the captain calls back.
  PERFORM pg_temp.run('a', format('public.remove_team_member(%L)',
    (SELECT id FROM public.team_members WHERE user_id = pg_temp.uid('e') AND left_at IS NULL)));
  PERFORM pg_temp.expect('removed', pg_temp.invite('b', 'e'), 'unavailable');
  PERFORM pg_temp.befriend('a', 'e');
  PERFORM pg_temp.expect('removed, by the captain', pg_temp.invite('a', 'e'), 'invited');

  -- An invitation ends after a month, with a block, or when the inviter leaves.
  PERFORM pg_temp.expect('before', pg_temp.invited('e'), 'Kispad a');
  UPDATE public.team_invitations SET created_at = now() - interval '31 days' WHERE invitee_id = pg_temp.uid('e');
  PERFORM pg_temp.expect('a month old', pg_temp.invited('e'), NULL);
  PERFORM pg_temp.expect('answer after that', pg_temp.answer('e', 'Kispad', true), 'invalid');
  PERFORM public.delete_old_team_invitations();
  PERFORM pg_temp.expect('only the old one is deleted', (SELECT string_agg(right(p.nickname, 1), ',' ORDER BY p.nickname)
    FROM public.team_invitations i JOIN public.profiles p ON p.id = i.invitee_id), 'd');
  PERFORM pg_temp.invite('a', 'f');
  PERFORM pg_temp.expect('f is invited', pg_temp.invited('f'), 'Kispad a');
  INSERT INTO public.blocks (blocker_id, blocked_id) VALUES (pg_temp.uid('f'), pg_temp.uid('b'));
  PERFORM pg_temp.expect('a member is blocked', pg_temp.invited('f'), NULL);
  PERFORM pg_temp.expect('state with a block', pg_temp.friends('a'), 'b member, c free, d invited, e free, f unavailable');
  DELETE FROM public.blocks WHERE blocker_id = pg_temp.uid('f');
  PERFORM pg_temp.expect('unblocked', pg_temp.invited('f'), 'Kispad a');
  PERFORM pg_temp.expect('d declines', pg_temp.answer('d', 'Kispad', false), 'declined');
  PERFORM pg_temp.run('a', 'public.leave_team()');
  PERFORM pg_temp.expect('the inviter left', pg_temp.invited('f'), NULL);
  PERFORM pg_temp.run('a', 'public.create_team(''Másik'')');
  PERFORM pg_temp.invite('a', 'd');
  PERFORM pg_temp.expect('declined, so not from a new team either', pg_temp.invited('d'), NULL);
  DELETE FROM auth.users WHERE id = pg_temp.uid('a');
  PERFORM pg_temp.expect('nothing stays of a deleted inviter', (SELECT count(*)::text FROM public.team_invitations), '0');
END;
$$;

ROLLBACK;

\echo 'team invitations checks: PASS'
