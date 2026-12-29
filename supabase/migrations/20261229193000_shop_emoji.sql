-- The shop, second round: packs of emoji instead of the ready-made sentences, more
-- crests, a new card, and "smash" instead of the scarves. Contract is verified by
-- supabase/sql_checks/shop_checks.sql. See docs/core_logic/shop.md.

-- What a user paid for the sentences goes back.
create function pg_temp.refund_phrases()
returns void
language plpgsql
as $$
declare
  v_row record;
begin
  for v_row in
    select i.user_id, i.item_code, -l.amount as paid
      from public.user_items i
      join public.shop_ledger l
        on l.user_id = i.user_id and l.type = 'purchase' and l.reference_id = i.item_code
     where i.item_code like 'phrases\_%'
  loop
    perform public.post_shop_points(v_row.user_id, 'adjustment', v_row.paid, 'refund:' || v_row.item_code);
  end loop;
end;
$$;
select pg_temp.refund_phrases();
drop function pg_temp.refund_phrases();

delete from public.challenge_phrases where phrase !~ '^free_[12]$';
delete from public.user_items where item_code like 'phrases\_%';
delete from public.shop_items where kind = 'phrases';

alter table public.shop_items drop constraint shop_items_kind_check;
alter table public.shop_items add constraint shop_items_kind_check
  check (kind in ('emoji', 'celebration', 'challenge_card', 'team_crest'));

insert into public.shop_items (sort_order, kind, price, code) values
  (1, 'emoji', 10, 'emoji_joy'),
  (2, 'emoji', 10, 'emoji_mad'),
  (3, 'emoji', 10, 'emoji_match'),
  (13, 'celebration', 10, 'celebration_smash'),
  (24, 'challenge_card', 10, 'card_crowd'),
  (41, 'team_crest', 15, 'crest_lion'),
  (42, 'team_crest', 15, 'crest_wolf'),
  (43, 'team_crest', 15, 'crest_bear'),
  (44, 'team_crest', 15, 'crest_eagle'),
  (45, 'team_crest', 15, 'crest_shark'),
  (46, 'team_crest', 15, 'crest_fox'),
  (47, 'team_crest', 15, 'crest_tiger'),
  (48, 'team_crest', 15, 'crest_boar'),
  (49, 'team_crest', 15, 'crest_dragon'),
  (50, 'team_crest', 15, 'crest_octopus');
-- The animals come first.
update public.shop_items set sort_order = sort_order + 30
 where code in ('crest_fire', 'crest_bolt', 'crest_paw', 'crest_rocket', 'crest_anchor');

-- Whoever has the scarves gets the new celebration for them.
insert into public.user_items (user_id, item_code, created_at)
select user_id, 'celebration_smash', created_at from public.user_items where item_code = 'celebration_scarves';
update public.shop_looks set celebration = 'celebration_smash' where celebration = 'celebration_scarves';
delete from public.user_items where item_code = 'celebration_scarves';
delete from public.shop_items where code = 'celebration_scarves';

-- "joy_1" is in the pack "emoji_joy", the "free" ones are everybody's.
create function public.can_send_emoji(p_user_id uuid, p_emoji text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select p_emoji like 'free\_%' or exists (
    select 1 from public.user_items
     where user_id = p_user_id and item_code = 'emoji_' || split_part(p_emoji, '_', 1));
$$;
revoke all on function public.can_send_emoji(uuid, text) from public, anon, authenticated, service_role;

create or replace function public.send_challenge_phrase(p_challenge_id uuid, p_phrase text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_challenge public.challenges;
  v_other uuid;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if p_phrase is null or p_phrase !~ '^(free_[12]|[a-z]+_[1-6])$'
     or p_phrase ~ '^free_[3-6]$' then
    raise exception 'invalid_phrase' using errcode = '22023';
  end if;
  select * into v_challenge from public.challenges where id = p_challenge_id;
  -- Null for somebody else's, and between blocked users.
  if not public.setting_on_for('shop_enabled', v_user_id)
     or v_challenge.status is distinct from 'finished'
     or public.challenge_to_json(v_challenge, v_user_id) is null then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_found');
  end if;
  if not public.can_send_emoji(v_user_id, p_phrase) then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_owned');
  end if;

  insert into public.challenge_phrases (challenge_id, user_id, phrase)
  values (p_challenge_id, v_user_id, p_phrase)
  on conflict do nothing;
  if not found then
    return jsonb_build_object('status', 'rejected', 'reason', 'already_sent');
  end if;
  select user_id into v_other
    from public.challenge_participants where challenge_id = p_challenge_id and user_id <> v_user_id;
  if public.setting_on_for('shop_enabled', v_other) then
    perform public.add_challenge_event(v_other, 'phrase', p_challenge_id);
  end if;
  return jsonb_build_object('status', 'sent');
end;
$$;

-- In the chats an emoji is the text ":joy_1:". Only the owner of the pack can send
-- it. Any other text between colons is only a text.
create function public.check_message_emoji()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_code text := btrim(new.content, ':');
  -- The column of the sender has another name in each chat.
  v_sender uuid := (to_jsonb(new) ->> tg_argv[0])::uuid;
begin
  if exists (select 1 from public.shop_items
              where kind = 'emoji' and code = 'emoji_' || split_part(v_code, '_', 1))
     and not public.can_send_emoji(v_sender, v_code) then
    raise exception 'emoji_not_owned' using errcode = '22023';
  end if;
  return new;
end;
$$;
revoke all on function public.check_message_emoji() from public, anon, authenticated, service_role;

create trigger messages_check_emoji before insert on public.messages
  for each row when (new.content ~ '^:[a-z]+_[1-9]:$')
  execute function public.check_message_emoji('sender_id');
create trigger team_messages_check_emoji before insert on public.team_messages
  for each row when (new.content ~ '^:[a-z]+_[1-9]:$')
  execute function public.check_message_emoji('user_id');
