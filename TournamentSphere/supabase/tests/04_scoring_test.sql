begin;
\ir _helpers.psql
select plan(28);

-- fixtures: organizer, scorer, outsider, 4 players; two events (3x21 knockout, 3x15 knockout)
select tests.create_user('44444444-0000-4000-8000-000000000001', '940000000001', 'Organizer', 'male', null, '{player,organizer}');
select tests.create_user('44444444-0000-4000-8000-000000000002', '940000000002', 'Scorer', 'female');
select tests.create_user('44444444-0000-4000-8000-000000000003', '940000000003', 'Outsider', 'male');
insert into public.tournaments (id, organizer_id, name, venue_id, start_date, end_date, status)
values ('44444444-0000-4000-9000-000000000001', '44444444-0000-4000-8000-000000000001', 'Score Test',
        '00000000-0000-4000-b000-000000000001', current_date + 1, current_date + 2, 'registration_closed');
insert into public.tournament_staff (tournament_id, user_id, role)
values ('44444444-0000-4000-9000-000000000001', '44444444-0000-4000-8000-000000000002', 'scorer');
insert into public.tournament_events (id, tournament_id, category, name, scoring_preset) values
  ('44444444-0000-4000-a000-000000000021', '44444444-0000-4000-9000-000000000001', 'OS', 'Classic 3x21', '3x21'),
  ('44444444-0000-4000-a000-000000000015', '44444444-0000-4000-9000-000000000001', 'OS', 'New 3x15', '3x15');
do $$
declare i int; v uuid;
begin
  for i in 1..4 loop
    v := ('44444444-0000-4000-8000-0000000001' || lpad(i::text, 2, '0'))::uuid;
    perform tests.create_user(v, '94000000010' || i, 'P' || i, 'male');
    insert into public.entries (event_id, player1_id, created_by, status, seed)
    values ('44444444-0000-4000-a000-000000000021', v, v, 'confirmed', i),
           ('44444444-0000-4000-a000-000000000015', v, v, 'confirmed', i);
  end loop;
end $$;

select tests.login('44444444-0000-4000-8000-000000000001');
select count(*) from public.generate_draw('44444444-0000-4000-a000-000000000021');
select count(*) from public.generate_draw('44444444-0000-4000-a000-000000000015');

create temp table ids as
select (select id from public.matches where event_id = '44444444-0000-4000-a000-000000000021' and round = 1 and position = 1) as m1,
       (select id from public.matches where event_id = '44444444-0000-4000-a000-000000000021' and round = 1 and position = 2) as m2,
       (select id from public.matches where event_id = '44444444-0000-4000-a000-000000000021' and round = 2) as f,
       (select id from public.matches where event_id = '44444444-0000-4000-a000-000000000015' and round = 1 and position = 1) as n1;
grant select on ids to authenticated;

-- ---------------- authorisation ----------------
select tests.login('44444444-0000-4000-8000-000000000003');
select throws_ok($$select public.start_match((select m1 from ids), 'a')$$, '42501', null,
                 'outsiders cannot score');

select tests.login('44444444-0000-4000-8000-000000000002');   -- assigned scorer
select is(public.start_match((select m1 from ids), 'a') ->> 'status', 'live', 'scorer starts the match');
select is((select status::text from public.tournaments where id = '44444444-0000-4000-9000-000000000001'),
          'in_progress', 'tournament moves to in_progress on first match');

-- ---------------- 3x21 rules ----------------
select is(tests.rallies((select m1 from ids), repeat('a', 10)) ->> 'interval', 'false', 'no interval at 10-0');
select is(public.record_rally((select m1 from ids), 'a') ->> 'interval', 'true', 'interval when leader reaches 11');
-- 11-0 -> 20-19 (9 a + 19 b), then 21-19
select tests.rallies((select m1 from ids), repeat('b', 19) || repeat('a', 9));
select is(public.record_rally((select m1 from ids), 'a') ->> 'game_over', 'true', '21-19 wins game 1');
select is((public.match_state((select m1 from ids)) -> 'games' -> 0 ->> 'points_a')::int, 21, 'game 1 recorded as 21');
select is(public.match_state((select m1 from ids)) ->> 'serving_side', 'a', 'game winner serves first in game 2');

-- game 2: 20-20 deuce, 21-20 is not enough, 22-20 wins
select tests.rallies((select m1 from ids), repeat('ab', 20));
select is(public.record_rally((select m1 from ids), 'b') ->> 'game_over', 'false', '20-21 does not end the game');
select tests.rallies((select m1 from ids), 'a');                       -- 21-21
select is(public.record_rally((select m1 from ids), 'b') ->> 'game_over', 'false', '21-22 (one-point lead) does not end the game');
select is(public.record_rally((select m1 from ids), 'b') ->> 'game_over', 'true', '21-23 wins game 2 by two');
select is(public.match_state((select m1 from ids)) ->> 'current_game', '3', 'deciding game 3 starts at 1-1');

-- game 3: cap at 30 — 29-29 then next point wins; change ends at 11 in the deciding game
select is(tests.rallies((select m1 from ids), repeat('a', 11)) ->> 'change_ends', 'true',
          'players change ends at 11 in the deciding game');
select tests.rallies((select m1 from ids), repeat('b', 11) || repeat('ab', 18));  -- 11-11 then 29-29
select is((public.match_state((select m1 from ids)) -> 'games' -> 2 ->> 'points_a')::int, 29, '29-29 reached');

-- STALE_STATE: a second scorer with an old version
select throws_ok(format($$select public.record_rally(%L, 'a', 1)$$, (select m1 from ids)), '40001', null,
                 'stale version rejected (two scorers)');

select is(public.record_rally((select m1 from ids), 'a') ->> 'match_over', 'true', '30-29 at the cap wins the match');
select is((select status::text from public.matches where id = (select m1 from ids)), 'completed', 'match completed');
select ok((select entry_a is not null from public.matches where id = (select f from ids)),
          'winner advanced into the final slot a');

-- undo the match point: match reopens, final slot cleared
select is(public.undo_last_rally((select m1 from ids)) ->> 'status', 'live', 'undo reopens the match');
select ok((select entry_a is null from public.matches where id = (select f from ids)), 'final slot cleared by undo');
select is((public.match_state((select m1 from ids)) -> 'games' -> 2 ->> 'points_a')::int, 29, 'score replayed to 29-29');
select is((select count(*)::int from public.rallies where match_id = (select m1 from ids)), 40 + 44 + 58,
          'rally log matches replayed state (142 rallies)');
select tests.rallies((select m1 from ids), 'a');

-- ---------------- 3x15 rules ----------------
select public.start_match((select n1 from ids), 'b');
select is(tests.rallies((select n1 from ids), repeat('a', 8)) ->> 'interval', 'true', '3x15: interval at 8');
select tests.rallies((select n1 from ids), repeat('b', 14) || repeat('a', 6));        -- 14-14
select is(public.record_rally((select n1 from ids), 'a') ->> 'game_over', 'false', '15-14 not enough');
select is(public.record_rally((select n1 from ids), 'a') ->> 'game_over', 'true', '16-14 wins');
select tests.rallies((select n1 from ids), repeat('ab', 20));                          -- 20-20 in game 2
select is(public.record_rally((select n1 from ids), 'b') ->> 'match_over', 'false', '3x15 cap: 20-21 wins game 2 (cap 21)');

-- ---------------- walkover + event completion ----------------
select tests.login('44444444-0000-4000-8000-000000000001');
select is(public.record_walkover((select m2 from ids), 'b', 'injury') ->> 'status', 'walkover', 'walkover recorded');
select tests.login('44444444-0000-4000-8000-000000000002');
select public.start_match((select f from ids), 'a');
select tests.rallies((select f from ids), repeat('a', 42));
select is((select status::text from public.tournament_events where id = '44444444-0000-4000-a000-000000000021'),
          'completed', 'final result completes the event');

select * from finish();
rollback;
