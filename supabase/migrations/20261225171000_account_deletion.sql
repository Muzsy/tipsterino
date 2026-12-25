-- Account deletion by the user.
-- Contract is verified by supabase/sql_checks/account_deletion_checks.sql.

-- Deletes the caller's account for good, together with every row that belongs
-- to it: profile, balance, movements, tickets, friends, messages, events.
-- Asks for the password, so that a phone left unlocked is not enough.
--
-- Returns {"deleted": true} or {"deleted": false, "reason": ...} with
-- wrong_password or rate_limited. Refusals are returned instead of raised,
-- because an exception would also undo the counting of the attempts.
create function public.delete_own_account(p_password text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_hash text;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;

  if not public.consume_bonus_rpc_token(v_user_id, 'delete_own_account', 300, 5) then
    return jsonb_build_object('deleted', false, 'reason', 'rate_limited');
  end if;

  select encrypted_password into v_hash from auth.users where id = v_user_id;
  if coalesce(v_hash, '') = ''
     or extensions.crypt(p_password, v_hash) is distinct from v_hash then
    return jsonb_build_object('deleted', false, 'reason', 'wrong_password');
  end if;

  delete from auth.users where id = v_user_id;
  return jsonb_build_object('deleted', true);
end;
$$;

revoke all on function public.delete_own_account(text)
  from public, anon, authenticated, service_role;
grant execute on function public.delete_own_account(text) to authenticated;
