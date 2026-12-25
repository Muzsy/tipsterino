\echo 'friends + chat permission checks starting...'

-- Every forbidden friends/messages operation is attempted as an authenticated
-- user and must fail; the allowed counterpart must keep working.
-- Everything runs in one transaction that is rolled back at the end.

BEGIN;

SET LOCAL search_path TO pg_catalog, public, auth;

INSERT INTO auth.users (id, raw_user_meta_data)
VALUES
  ('f0000000-0000-0000-0000-00000000000a', '{"nickname":"perm_test_a","avatar_key":"default","consents":["adult","terms","privacy"]}'::jsonb),
  ('f0000000-0000-0000-0000-00000000000b', '{"nickname":"perm_test_b","avatar_key":"default","consents":["adult","terms","privacy"]}'::jsonb),
  ('f0000000-0000-0000-0000-00000000000c', '{"nickname":"perm_test_c","avatar_key":"default","consents":["adult","terms","privacy"]}'::jsonb);

-- ---------------------------------------------------------------------------
-- Structure: realtime publication, primary keys, privileges
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_table text;
  v_column text;
BEGIN
  FOREACH v_table IN ARRAY ARRAY['friends', 'messages'] LOOP
    IF NOT EXISTS (
      SELECT 1 FROM pg_publication_tables
       WHERE pubname = 'supabase_realtime'
         AND schemaname = 'public'
         AND tablename = v_table
    ) THEN
      RAISE EXCEPTION 'realtime: public.% is missing from supabase_realtime', v_table;
    END IF;

    -- A published table without a replica identity rejects UPDATE and DELETE.
    IF NOT EXISTS (
      SELECT 1 FROM pg_index
       WHERE indrelid = format('public.%I', v_table)::regclass
         AND indisprimary
    ) THEN
      RAISE EXCEPTION 'realtime: public.% has no primary key', v_table;
    END IF;

    IF has_table_privilege('anon', format('public.%I', v_table), 'SELECT, INSERT, UPDATE, DELETE') THEN
      RAISE EXCEPTION 'privileges: anon can access public.%', v_table;
    END IF;

    IF has_table_privilege('authenticated', format('public.%I', v_table), 'TRUNCATE') THEN
      RAISE EXCEPTION 'privileges: authenticated can truncate public.%', v_table;
    END IF;
  END LOOP;

  FOREACH v_column IN ARRAY ARRAY['user_id', 'friend_id', 'created_at'] LOOP
    IF has_column_privilege('authenticated', 'public.friends', v_column, 'UPDATE') THEN
      RAISE EXCEPTION 'privileges: authenticated can update friends.%', v_column;
    END IF;
  END LOOP;

  FOREACH v_column IN ARRAY ARRAY['id', 'sender_id', 'receiver_id', 'content', 'created_at'] LOOP
    IF has_column_privilege('authenticated', 'public.messages', v_column, 'UPDATE') THEN
      RAISE EXCEPTION 'privileges: authenticated can update messages.%', v_column;
    END IF;
  END LOOP;
END;
$$;

-- ---------------------------------------------------------------------------
-- Friends
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_a uuid := 'f0000000-0000-0000-0000-00000000000a';
  v_b uuid := 'f0000000-0000-0000-0000-00000000000b';
  v_c uuid := 'f0000000-0000-0000-0000-00000000000c';
  v_status text;
  v_count integer;
BEGIN
  PERFORM set_config('request.jwt.claim.role', 'authenticated', true);
  SET LOCAL ROLE authenticated;

  -- A is the requester.
  PERFORM set_config('request.jwt.claim.sub', v_a::text, true);

  FOREACH v_status IN ARRAY ARRAY['accepted', 'rejected'] LOOP
    BEGIN
      INSERT INTO public.friends (user_id, friend_id, status) VALUES (v_a, v_b, v_status);
      RAISE EXCEPTION 'friends: request can be created as %', v_status;
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
  END LOOP;

  BEGIN
    INSERT INTO public.friends (user_id, friend_id, status) VALUES (v_b, v_a, 'pending');
    RAISE EXCEPTION 'friends: request can be created in the name of someone else';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  INSERT INTO public.friends (user_id, friend_id, status) VALUES (v_a, v_b, 'pending');

  UPDATE public.friends SET status = 'accepted' WHERE user_id = v_a AND friend_id = v_b;
  GET DIAGNOSTICS v_count = ROW_COUNT;
  IF v_count <> 0 THEN
    RAISE EXCEPTION 'friends: requester can accept the own request';
  END IF;

  -- C is not a participant.
  PERFORM set_config('request.jwt.claim.sub', v_c::text, true);

  SELECT count(*) INTO v_count FROM public.friends;
  IF v_count <> 0 THEN
    RAISE EXCEPTION 'friends: outsider can see the relationship';
  END IF;

  UPDATE public.friends SET status = 'accepted';
  GET DIAGNOSTICS v_count = ROW_COUNT;
  IF v_count <> 0 THEN
    RAISE EXCEPTION 'friends: outsider can update the relationship';
  END IF;

  DELETE FROM public.friends;
  GET DIAGNOSTICS v_count = ROW_COUNT;
  IF v_count <> 0 THEN
    RAISE EXCEPTION 'friends: outsider can delete the relationship';
  END IF;

  -- B is the addressee.
  PERFORM set_config('request.jwt.claim.sub', v_b::text, true);

  BEGIN
    INSERT INTO public.friends (user_id, friend_id, status) VALUES (v_b, v_a, 'pending');
    RAISE EXCEPTION 'friends: the reverse pair can be created';
  EXCEPTION WHEN unique_violation THEN NULL;
  END;

  BEGIN
    UPDATE public.friends SET user_id = v_c WHERE user_id = v_a AND friend_id = v_b;
    RAISE EXCEPTION 'friends: participants can be rewritten';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  UPDATE public.friends SET status = 'accepted' WHERE user_id = v_a AND friend_id = v_b;
  GET DIAGNOSTICS v_count = ROW_COUNT;
  IF v_count <> 1 THEN
    RAISE EXCEPTION 'friends: addressee cannot accept the request';
  END IF;

  -- An answered request is final.
  UPDATE public.friends SET status = 'rejected' WHERE user_id = v_a AND friend_id = v_b;
  GET DIAGNOSTICS v_count = ROW_COUNT;
  IF v_count <> 0 THEN
    RAISE EXCEPTION 'friends: an answered request can be changed';
  END IF;

  -- Either friend can end an accepted friendship.
  PERFORM set_config('request.jwt.claim.sub', v_a::text, true);
  DELETE FROM public.friends WHERE user_id = v_a AND friend_id = v_b;
  GET DIAGNOSTICS v_count = ROW_COUNT;
  IF v_count <> 1 THEN
    RAISE EXCEPTION 'friends: requester cannot remove an accepted friend';
  END IF;

  -- Rejected request: the requester cannot retry, the addressee can start over.
  INSERT INTO public.friends (user_id, friend_id, status) VALUES (v_a, v_b, 'pending');
  PERFORM set_config('request.jwt.claim.sub', v_b::text, true);
  UPDATE public.friends SET status = 'rejected' WHERE user_id = v_a AND friend_id = v_b;
  GET DIAGNOSTICS v_count = ROW_COUNT;
  IF v_count <> 1 THEN
    RAISE EXCEPTION 'friends: addressee cannot reject the request';
  END IF;

  PERFORM set_config('request.jwt.claim.sub', v_a::text, true);
  DELETE FROM public.friends WHERE user_id = v_a AND friend_id = v_b;
  GET DIAGNOSTICS v_count = ROW_COUNT;
  IF v_count <> 0 THEN
    RAISE EXCEPTION 'friends: requester can delete the rejection and retry';
  END IF;

  BEGIN
    INSERT INTO public.friends (user_id, friend_id, status) VALUES (v_a, v_b, 'pending');
    RAISE EXCEPTION 'friends: rejected requester can send a new request';
  EXCEPTION WHEN unique_violation THEN NULL;
  END;

  PERFORM set_config('request.jwt.claim.sub', v_b::text, true);
  DELETE FROM public.friends WHERE user_id = v_a AND friend_id = v_b;
  INSERT INTO public.friends (user_id, friend_id, status) VALUES (v_b, v_a, 'pending');

  RESET ROLE;
  DELETE FROM public.friends WHERE user_id = v_b AND friend_id = v_a;
END;
$$;

-- ---------------------------------------------------------------------------
-- Messages
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_a uuid := 'f0000000-0000-0000-0000-00000000000a';
  v_b uuid := 'f0000000-0000-0000-0000-00000000000b';
  v_c uuid := 'f0000000-0000-0000-0000-00000000000c';
  v_status text;
  v_count integer;
BEGIN
  PERFORM set_config('request.jwt.claim.role', 'authenticated', true);
  PERFORM set_config('request.jwt.claim.sub', v_a::text, true);

  -- No relationship, a pending and a rejected request must all block sending.
  FOREACH v_status IN ARRAY ARRAY['none', 'pending', 'rejected'] LOOP
    RESET ROLE;
    DELETE FROM public.friends WHERE user_id = v_a AND friend_id = v_b;
    IF v_status <> 'none' THEN
      INSERT INTO public.friends (user_id, friend_id, status) VALUES (v_a, v_b, v_status);
    END IF;
    SET LOCAL ROLE authenticated;

    BEGIN
      INSERT INTO public.messages (sender_id, receiver_id, content) VALUES (v_a, v_b, 'no');
      RAISE EXCEPTION 'messages: can be sent with relationship status %', v_status;
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
  END LOOP;

  RESET ROLE;
  UPDATE public.friends SET status = 'accepted' WHERE user_id = v_a AND friend_id = v_b;
  SET LOCAL ROLE authenticated;

  -- Friends can write to each other, whoever sent the request.
  INSERT INTO public.messages (sender_id, receiver_id, content) VALUES (v_a, v_b, 'hello');

  PERFORM set_config('request.jwt.claim.sub', v_b::text, true);
  INSERT INTO public.messages (sender_id, receiver_id, content) VALUES (v_b, v_a, 'hi');

  BEGIN
    INSERT INTO public.messages (sender_id, receiver_id, content) VALUES (v_a, v_b, 'forged');
    RAISE EXCEPTION 'messages: can be sent in the name of someone else';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  -- Receiver: only read_at is writable.
  BEGIN
    UPDATE public.messages SET content = 'edited' WHERE sender_id = v_a;
    RAISE EXCEPTION 'messages: receiver can edit the content';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  UPDATE public.messages SET read_at = now() WHERE sender_id = v_a AND receiver_id = v_b;
  GET DIAGNOSTICS v_count = ROW_COUNT;
  IF v_count <> 1 THEN
    RAISE EXCEPTION 'messages: receiver cannot mark the message as read';
  END IF;

  -- Sender: cannot touch read_at.
  UPDATE public.messages SET read_at = now() WHERE sender_id = v_b AND receiver_id = v_a;
  GET DIAGNOSTICS v_count = ROW_COUNT;
  IF v_count <> 0 THEN
    RAISE EXCEPTION 'messages: sender can mark the own message as read';
  END IF;

  BEGIN
    DELETE FROM public.messages;
    RAISE EXCEPTION 'messages: participant can delete messages';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  -- Outsider sees nothing.
  PERFORM set_config('request.jwt.claim.sub', v_c::text, true);
  SELECT count(*) INTO v_count FROM public.messages;
  IF v_count <> 0 THEN
    RAISE EXCEPTION 'messages: outsider can read the conversation';
  END IF;

  RESET ROLE;
END;
$$;

ROLLBACK;

\echo 'friends + chat permission checks: PASS'
