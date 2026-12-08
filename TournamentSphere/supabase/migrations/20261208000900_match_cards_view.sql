-- Read model for scoreboards and "live now" lists: one row per match with
-- display names and the current game score. security_invoker => caller's RLS.

create or replace function public.entry_display_name(p_entry uuid)
returns text language sql stable security invoker set search_path = public as $$
  select p1.full_name || coalesce(' / ' || p2.full_name, '')
    from public.entries e
    join public.profiles p1 on p1.id = e.player1_id
    left join public.profiles p2 on p2.id = e.player2_id
   where e.id = p_entry
$$;

create or replace view public.match_cards with (security_invoker = true) as
select m.id, m.event_id, ev.name as event_name, ev.category,
       t.id as tournament_id, t.name as tournament_name,
       m.round, m.position, m.status, m.court, m.scheduled_at,
       m.entry_a, m.entry_b, m.winner_entry,
       public.entry_display_name(m.entry_a) as side_a,
       public.entry_display_name(m.entry_b) as side_b,
       m.games_a, m.games_b, m.current_game, m.serving_side,
       g.points_a, g.points_b, m.version, m.updated_at
  from public.matches m
  join public.tournament_events ev on ev.id = m.event_id
  join public.tournaments t on t.id = ev.tournament_id
  left join public.match_games g on g.match_id = m.id and g.game_no = m.current_game;

grant select on public.match_cards to anon, authenticated;
grant execute on function public.entry_display_name(uuid) to anon, authenticated;
