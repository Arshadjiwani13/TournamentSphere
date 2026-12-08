-- =============================================================================
-- Live scoring (BWF rally-point system, parameterised by the event's scoring):
--   * a game is won at points_to_win with a lead of win_by, or on reaching cap
--   * the match is won on games_to_win games
--   * the rally winner serves next; the game winner serves first in the next game
--   * interval when the leader first reaches interval_at; in the deciding game
--     the players also change ends at that moment
-- Every rally is logged; undo deletes the last rally and replays the log, so the
-- derived state can never drift from the audit trail.
-- =============================================================================

create or replace function public._scoring_for_match(p_match uuid)
returns jsonb language sql stable security definer set search_path = public as $$
  select e.scoring from public.matches m join public.tournament_events e on e.id = m.event_id
   where m.id = p_match
$$;

-- Applies one rally to a match. No authorisation here (callers check).
-- Returns flags for the scorer UI.
create or replace function public._apply_rally(p_match uuid, p_winner char, p_log boolean)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  m          public.matches;
  g          public.match_games;
  sc         jsonb := public._scoring_for_match(p_match);
  v_to_win   int   := (sc ->> 'points_to_win')::int;
  v_by       int   := (sc ->> 'win_by')::int;
  v_cap      int   := (sc ->> 'cap')::int;
  v_games    int   := (sc ->> 'games_to_win')::int;
  v_int_at   int   := (sc ->> 'interval_at')::int;
  v_w        int;
  v_l        int;
  v_game_over  boolean := false;
  v_match_over boolean := false;
  v_interval   boolean := false;
  v_change     boolean := false;
begin
  select * into m from public.matches where id = p_match for update;
  select * into g from public.match_games where match_id = p_match and game_no = m.current_game for update;

  if p_winner = 'a' then g.points_a := g.points_a + 1; else g.points_b := g.points_b + 1; end if;
  v_w := case when p_winner = 'a' then g.points_a else g.points_b end;
  v_l := case when p_winner = 'a' then g.points_b else g.points_a end;

  -- Interval: leader reaches interval_at for the first time in this game.
  if v_w = v_int_at and v_l < v_int_at then
    v_interval := true;
    v_change := (m.current_game = 2 * v_games - 1);   -- deciding game
  end if;

  if (v_w >= v_to_win and v_w - v_l >= v_by) or v_w >= v_cap then
    v_game_over := true;
    g.winner_side := p_winner;
    g.completed_at := now();
    if p_winner = 'a' then m.games_a := m.games_a + 1; else m.games_b := m.games_b + 1; end if;
    v_interval := false; v_change := false;
  end if;

  update public.match_games
     set points_a = g.points_a, points_b = g.points_b,
         winner_side = g.winner_side, completed_at = g.completed_at
   where match_id = p_match and game_no = g.game_no;

  if p_log then
    insert into public.rallies (match_id, game_no, winner_side, points_a, points_b)
    values (p_match, g.game_no, p_winner, g.points_a, g.points_b);
  end if;

  m.serving_side := p_winner;
  if v_game_over then
    if greatest(m.games_a, m.games_b) >= v_games then
      v_match_over := true;
      m.status := 'completed';
      m.winner_entry := case when m.games_a > m.games_b then m.entry_a else m.entry_b end;
      m.completed_at := now();
    else
      m.current_game := m.current_game + 1;
      insert into public.match_games (match_id, game_no) values (p_match, m.current_game);
    end if;
  end if;

  update public.matches
     set serving_side = m.serving_side, games_a = m.games_a, games_b = m.games_b,
         current_game = m.current_game, status = m.status, winner_entry = m.winner_entry,
         completed_at = m.completed_at, version = version + 1
   where id = p_match;

  if v_match_over then
    perform public._advance_winner(p_match);
  end if;

  return jsonb_build_object('game_over', v_game_over, 'match_over', v_match_over,
                            'interval', v_interval, 'change_ends', v_change);
end $$;

-- Full scoreboard state for clients.
create or replace function public.match_state(p_match uuid)
returns jsonb language sql stable security invoker set search_path = public as $$
  select jsonb_build_object(
    'match_id', m.id, 'event_id', m.event_id, 'round', m.round, 'position', m.position,
    'status', m.status, 'entry_a', m.entry_a, 'entry_b', m.entry_b,
    'winner_entry', m.winner_entry, 'serving_side', m.serving_side,
    'current_game', m.current_game, 'games_a', m.games_a, 'games_b', m.games_b,
    'court', m.court, 'version', m.version, 'scoring', e.scoring,
    'games', coalesce((select jsonb_agg(jsonb_build_object('game_no', g.game_no,
                         'points_a', g.points_a, 'points_b', g.points_b, 'winner_side', g.winner_side)
                         order by g.game_no)
                         from public.match_games g where g.match_id = m.id), '[]'::jsonb))
  from public.matches m join public.tournament_events e on e.id = m.event_id
  where m.id = p_match
$$;

create or replace function public.assign_court(p_match uuid, p_court text, p_scheduled_at timestamptz default null)
returns public.matches language plpgsql security definer set search_path = public as $$
declare m public.matches;
begin
  select * into m from public.matches where id = p_match for update;
  if not found then raise exception 'NOT_FOUND: match' using errcode = 'P0002'; end if;
  if not public.can_manage_tournament(public.event_tournament(m.event_id)) then
    raise exception 'FORBIDDEN' using errcode = '42501';
  end if;
  update public.matches set court = p_court, scheduled_at = coalesce(p_scheduled_at, scheduled_at)
   where id = p_match returning * into m;
  return m;
end $$;

create or replace function public.start_match(p_match uuid, p_first_server char default 'a')
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  m public.matches;
  v_tournament uuid;
begin
  select * into m from public.matches where id = p_match for update;
  if not found then raise exception 'NOT_FOUND: match' using errcode = 'P0002'; end if;
  v_tournament := public.event_tournament(m.event_id);
  if not public.can_score_tournament(v_tournament) then
    raise exception 'FORBIDDEN: not a scorer for this tournament' using errcode = '42501';
  end if;
  if m.status <> 'scheduled' or m.entry_a is null or m.entry_b is null then
    raise exception 'INVALID_STATE: match is %', m.status using errcode = '55000';
  end if;
  if p_first_server not in ('a', 'b') then
    raise exception 'INVALID_ARGUMENT: first server must be a or b' using errcode = '22023';
  end if;

  update public.matches
     set status = 'live', started_at = now(), first_server = p_first_server,
         serving_side = p_first_server, current_game = 1, games_a = 0, games_b = 0,
         version = version + 1
   where id = p_match;
  insert into public.match_games (match_id, game_no) values (p_match, 1)
    on conflict do nothing;

  update public.tournament_events set status = 'in_progress'
   where id = m.event_id and status = 'draw_published';
  update public.tournaments set status = 'in_progress'
   where id = v_tournament and status = 'registration_closed';

  return public.match_state(p_match);
end $$;

-- p_expected_version: pass the version the scorer's screen is showing; a
-- mismatch means another scorer recorded a rally first (STALE_STATE).
create or replace function public.record_rally(p_match uuid, p_winner char, p_expected_version int default null)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  m       public.matches;
  v_flags jsonb;
begin
  select * into m from public.matches where id = p_match for update;
  if not found then raise exception 'NOT_FOUND: match' using errcode = 'P0002'; end if;
  if not public.can_score_tournament(public.event_tournament(m.event_id)) then
    raise exception 'FORBIDDEN: not a scorer for this tournament' using errcode = '42501';
  end if;
  if m.status <> 'live' then
    raise exception 'INVALID_STATE: match is %', m.status using errcode = '55000';
  end if;
  if p_winner not in ('a', 'b') then
    raise exception 'INVALID_ARGUMENT: winner must be a or b' using errcode = '22023';
  end if;
  if p_expected_version is not null and p_expected_version <> m.version then
    raise exception 'STALE_STATE: expected version %, current %', p_expected_version, m.version
      using errcode = '40001';
  end if;

  v_flags := public._apply_rally(p_match, p_winner, true);
  return public.match_state(p_match) || v_flags;
end $$;

-- Undo the last rally (also reopens a just-finished match if the next round
-- match has not started yet).
create or replace function public.undo_last_rally(p_match uuid)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  m        public.matches;
  nx       public.matches;
  v_last   bigint;
  r        record;
begin
  select * into m from public.matches where id = p_match for update;
  if not found then raise exception 'NOT_FOUND: match' using errcode = 'P0002'; end if;
  if not public.can_score_tournament(public.event_tournament(m.event_id)) then
    raise exception 'FORBIDDEN' using errcode = '42501';
  end if;
  if m.status not in ('live', 'completed') then
    raise exception 'INVALID_STATE: match is %', m.status using errcode = '55000';
  end if;

  select max(id) into v_last from public.rallies where match_id = p_match;
  if v_last is null then
    raise exception 'NOTHING_TO_UNDO' using errcode = '55000';
  end if;

  if m.status = 'completed' then
    if m.next_match_id is not null then
      select * into nx from public.matches where id = m.next_match_id for update;
      if nx.status not in ('pending', 'scheduled') then
        raise exception 'UNDO_BLOCKED: next round match has started' using errcode = '55000';
      end if;
      update public.matches
         set entry_a = case when m.next_slot = 'a' then null else entry_a end,
             entry_b = case when m.next_slot = 'b' then null else entry_b end,
             status = 'pending'
       where id = nx.id;
    end if;
    -- reopen event/tournament if the final was undone
    update public.tournament_events set status = 'in_progress' where id = m.event_id and status = 'completed';
    update public.tournaments set status = 'in_progress'
     where id = public.event_tournament(m.event_id) and status = 'completed';
  end if;

  delete from public.rallies where id = v_last;

  -- Reset and replay the remaining log.
  delete from public.match_games where match_id = p_match;
  update public.matches
     set status = 'live', winner_entry = null, completed_at = null,
         current_game = 1, games_a = 0, games_b = 0, serving_side = first_server
   where id = p_match;
  insert into public.match_games (match_id, game_no) values (p_match, 1);
  for r in select winner_side from public.rallies where match_id = p_match order by id loop
    perform public._apply_rally(p_match, r.winner_side, false);
  end loop;
  update public.matches set version = version + 1 where id = p_match;

  return public.match_state(p_match);
end $$;

-- Walkover (before play) or retirement (during play).
create or replace function public.record_walkover(p_match uuid, p_winner char, p_reason text)
returns jsonb language plpgsql security definer set search_path = public as $$
declare m public.matches;
begin
  select * into m from public.matches where id = p_match for update;
  if not found then raise exception 'NOT_FOUND: match' using errcode = 'P0002'; end if;
  if not public.can_score_tournament(public.event_tournament(m.event_id)) then
    raise exception 'FORBIDDEN' using errcode = '42501';
  end if;
  if m.status not in ('scheduled', 'live') or m.entry_a is null or m.entry_b is null then
    raise exception 'INVALID_STATE: match is %', m.status using errcode = '55000';
  end if;
  if p_winner not in ('a', 'b') then
    raise exception 'INVALID_ARGUMENT: winner must be a or b' using errcode = '22023';
  end if;

  update public.matches
     set status = case when m.status = 'live' then 'retired'::public.match_status
                       else 'walkover'::public.match_status end,
         winner_entry = case when p_winner = 'a' then entry_a else entry_b end,
         completed_at = now(), result_note = p_reason, version = version + 1
   where id = p_match;
  perform public._advance_winner(p_match);
  return public.match_state(p_match);
end $$;
