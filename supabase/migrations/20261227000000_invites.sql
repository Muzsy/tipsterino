-- Invite links: whoever registers with the code of a user gets a friend request
-- from that user. Contract is verified by supabase/sql_checks/invites_checks.sql.
-- See docs/core_logic/invites.md.

create table public.invites (
  code text primary key check (code ~ '^[a-z2-9]{10}$'),
  -- Later also "team", with the id of the team.
  kind text not null default 'friend' check (kind in ('friend')),
  user_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  -- A new code replaces the old one, whose links stop working.
  constraint invites_one_per_user unique (user_id, kind)
);

alter table public.invites enable row level security;
revoke all on table public.invites from public, anon, authenticated, service_role;

-- 10 characters of 32, without the easily confused 0, 1, l and o.
create function public.new_invite_code()
returns text
language sql
volatile
set search_path = ''
as $$
  select string_agg(
           substr('abcdefghijkmnpqrstuvwxyz23456789', get_byte(b.bytes, i) % 32 + 1, 1), '')
    from (select extensions.gen_random_bytes(10) as bytes) b, generate_series(0, 9) as i;
$$;

-- The caller's code, created at the first call.
create function public.get_invite_code()
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_code text;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  insert into public.invites (code, user_id) values (public.new_invite_code(), v_user_id)
  on conflict (user_id, kind) do nothing;
  select code into v_code from public.invites where user_id = v_user_id and kind = 'friend';
  return v_code;
end;
$$;

-- For a code that got into the wrong hands: the earlier links stop working.
create function public.replace_invite_code()
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_code text := public.new_invite_code();
begin
  if auth.uid() is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  insert into public.invites (code, user_id) values (v_code, auth.uid())
  on conflict (user_id, kind) do update set code = excluded.code, created_at = now();
  return v_code;
end;
$$;

-- Who invites, for the page behind the link. Guests may ask too. Null for an
-- unknown or replaced code, and when one of the two blocked the other.
create function public.get_invite(p_code text)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object('kind', i.kind, 'nickname', p.nickname, 'avatar_key', p.avatar_key)
    from public.invites i
    join public.public_profiles p on p.id = i.user_id
   where i.code = lower(btrim(p_code));
$$;

-- A friend request from the owner of the code to the given user.
-- Returns requested, exists (any earlier request or friendship), self or invalid.
create function public.request_from_inviter(p_code text, p_user_id uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_inviter uuid;
begin
  select user_id into v_inviter
    from public.invites where code = lower(btrim(p_code)) and kind = 'friend';
  if v_inviter is null then
    return 'invalid';
  end if;
  if v_inviter = p_user_id then
    return 'self';
  end if;
  insert into public.friends (user_id, friend_id, status) values (v_inviter, p_user_id, 'pending')
  on conflict do nothing;
  return case when found then 'requested' else 'exists' end;
exception when insufficient_privilege then
  -- Blocked, in either direction. Must not be told apart from a wrong code.
  return 'invalid';
end;
$$;

-- For a signed-in user who opens an invite link. Returns {"status": ...} with the
-- values of request_from_inviter(), or rate_limited.
create function public.redeem_invite(p_code text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if not public.consume_bonus_rpc_token(v_user_id, 'redeem_invite', 3600, 20) then
    return jsonb_build_object('status', 'rate_limited');
  end if;
  return jsonb_build_object('status', public.request_from_inviter(p_code, v_user_id));
end;
$$;

-- The app sends the code as "invite_code" among the registration data. It takes
-- effect once, when the address is confirmed. Whatever is wrong with the code or
-- the request, the registration goes on.
create function public.redeem_invite_on_confirmation()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.request_from_inviter(new.raw_user_meta_data ->> 'invite_code', new.id);
  return null;
exception when others then
  raise warning 'the invite of % was not redeemed: % (%)', new.id, sqlerrm, sqlstate;
  return null;
end;
$$;

-- Runs after create_profile_on_signup_trigger: triggers fire in the order of
-- their names, and the request needs the profile.
create trigger redeem_invite_on_confirmed_signup
  after insert on auth.users
  for each row
  when (new.email_confirmed_at is not null and new.raw_user_meta_data ? 'invite_code')
  execute function public.redeem_invite_on_confirmation();

create trigger redeem_invite_on_email_confirmation
  after update on auth.users
  for each row
  when (old.email_confirmed_at is null and new.email_confirmed_at is not null
        and new.raw_user_meta_data ? 'invite_code')
  execute function public.redeem_invite_on_confirmation();

revoke all on function
  public.new_invite_code(),
  public.get_invite_code(),
  public.replace_invite_code(),
  public.get_invite(text),
  public.request_from_inviter(text, uuid),
  public.redeem_invite(text),
  public.redeem_invite_on_confirmation()
  from public, anon, authenticated, service_role;
grant execute on function public.get_invite(text) to anon, authenticated;
grant execute on function
  public.get_invite_code(),
  public.replace_invite_code(),
  public.redeem_invite(text)
  to authenticated;
