-- =============================================================================
-- Scorer and scoreboard screens: richer match state, scorer's match list
-- =============================================================================

-- "Final", "Semi-final", "Quarter-final", otherwise "Round n".
create or replace function public.round_label(p_format public.draw_format, p_round int, p_total int)
returns text language sql immutable as $$
  select case
    when p_format = 'round_robin' then 'Round ' || p_round
    when p_round = p_total then 'Final'
    when p_round = p_total - 1 then 'Semi-final'
    when p_round = p_total - 2 then 'Quarter-final'
    else 'Round ' || p_round end
$$;

-- Adds display fields (names, event, tournament, round label) and whether the
-- caller may score. Existing keys are unchanged.
create or replace function public.match_state(p_match uuid)
returns jsonb language sql stable security invoker set search_path = public as $$
  select jsonb_build_object(
    'match_id', m.id, 'event_id', m.event_id, 'round', m.round, 'position', m.position,
    'status', m.status, 'entry_a', m.entry_a, 'entry_b', m.entry_b,
    'winner_entry', m.winner_entry, 'serving_side', m.serving_side,
    'current_game', m.current_game, 'games_a', m.games_a, 'games_b', m.games_b,
    'court', m.court, 'version', m.version, 'scoring', e.scoring,
    'result_note', m.result_note,
    'side_a', public.entry_display_name(m.entry_a),
    'side_b', public.entry_display_name(m.entry_b),
    'event_name', e.name, 'category', e.category, 'format', e.format,
    'tournament_id', t.id, 'tournament_name', t.name,
    'round_label', public.round_label(e.format, m.round,
                     (select max(x.round) from public.matches x where x.event_id = m.event_id)),
    'can_score', public.can_score_tournament(t.id),
    'games', coalesce((select jsonb_agg(jsonb_build_object('game_no', g.game_no,
                         'points_a', g.points_a, 'points_b', g.points_b, 'winner_side', g.winner_side)
                         order by g.game_no)
                         from public.match_games g where g.match_id = m.id), '[]'::jsonb))
  from public.matches m
  join public.tournament_events e on e.id = m.event_id
  join public.tournaments t on t.id = e.tournament_id
  where m.id = p_match
$$;

-- Matches the caller can score: live first, then ready, then waiting for
-- earlier results, then those finished in the last 2 hours (undo still possible).
create or replace function public.scorer_matches()
returns table (id uuid, tournament_id uuid, tournament_name text, event_name text, category public.event_category,
               round_label text, court text, status public.match_status, side_a text, side_b text,
               games_a smallint, games_b smallint, points_a smallint, points_b smallint, scheduled_at timestamptz)
language sql stable security invoker set search_path = public as $$
  select c.id, c.tournament_id, c.tournament_name, c.event_name, c.category,
         public.round_label(e.format, c.round, (select max(x.round) from public.matches x where x.event_id = c.event_id)),
         c.court, c.status, c.side_a, c.side_b, c.games_a, c.games_b, c.points_a, c.points_b, c.scheduled_at
    from public.match_cards c
    join public.tournament_events e on e.id = c.event_id
    join public.matches m on m.id = c.id
   where auth.uid() is not null
     and public.can_score_tournament(c.tournament_id)
     and (c.status in ('live', 'scheduled', 'pending')
          or (c.status in ('completed', 'walkover', 'retired') and m.completed_at > now() - interval '2 hours'))
   order by case c.status when 'live' then 0 when 'scheduled' then 1 when 'pending' then 2 else 3 end,
            c.court nulls last, c.round, c.position
$$;

grant execute on function public.round_label(public.draw_format, int, int) to anon, authenticated;
grant execute on function public.scorer_matches() to authenticated;
