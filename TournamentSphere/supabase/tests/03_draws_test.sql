begin;
\ir _helpers.psql
select plan(14);

select is(public.bracket_order(8), '{1,8,4,5,2,7,3,6}'::int[], 'standard 8-draw seeding order');
select is(public.bracket_order(16), '{1,16,8,9,4,13,5,12,2,15,7,10,3,14,6,11}'::int[], 'standard 16-draw seeding order');

-- organizer + tournament with three free events
select tests.create_user('33333333-0000-4000-8000-000000000001', '930000000001', 'Organizer', 'male', null, '{player,organizer}');
insert into public.tournaments (id, organizer_id, name, venue_id, start_date, end_date, status)
values ('33333333-0000-4000-9000-000000000001', '33333333-0000-4000-8000-000000000001', 'Draw Test',
        '00000000-0000-4000-b000-000000000001', current_date + 10, current_date + 11, 'registration_open');
insert into public.tournament_events (id, tournament_id, category, name, format) values
  ('33333333-0000-4000-a000-000000000005', '33333333-0000-4000-9000-000000000001', 'OS', 'KO5', 'knockout'),
  ('33333333-0000-4000-a000-000000000008', '33333333-0000-4000-9000-000000000001', 'OS', 'KO8', 'knockout'),
  ('33333333-0000-4000-a000-000000000009', '33333333-0000-4000-9000-000000000001', 'OS', 'RR5', 'round_robin');

-- 8 players; seeds 1 and 2 in KO5
do $$
declare i int; v uuid;
begin
  for i in 1..8 loop
    v := ('33333333-0000-4000-8000-0000000001' || lpad(i::text, 2, '0'))::uuid;
    perform tests.create_user(v, '93000000010' || i, 'P' || i, 'male');
    insert into public.entries (event_id, player1_id, created_by, status, seed)
    values ('33333333-0000-4000-a000-000000000008', v, v, 'confirmed', null);
    if i <= 5 then
      insert into public.entries (event_id, player1_id, created_by, status, seed)
      values ('33333333-0000-4000-a000-000000000005', v, v, 'confirmed', case when i <= 2 then i end);
      insert into public.entries (event_id, player1_id, created_by, status)
      values ('33333333-0000-4000-a000-000000000009', v, v, 'confirmed');
    end if;
  end loop;
end $$;

select tests.login('33333333-0000-4000-8000-000000000001');
select throws_like($$select public.generate_draw('33333333-0000-4000-a000-000000000005')$$,
                   'INVALID_STATE%', 'draw requires registration to be closed');
select public.close_registration('33333333-0000-4000-9000-000000000001');

-- KO with 5 entries -> 8-draw, 7 matches, 3 byes
select is((select count(*)::int from public.generate_draw('33333333-0000-4000-a000-000000000005')), 7,
          '5 entries -> 7 matches in an 8 draw');
select is((select count(*)::int from public.matches where event_id = '33333333-0000-4000-a000-000000000005' and status = 'bye'),
          3, '3 byes');
select is((select count(*)::int from public.matches where event_id = '33333333-0000-4000-a000-000000000005'
             and round = 1 and status = 'scheduled'), 1, 'one real first-round match');
select ok(exists (select 1 from public.matches m join public.entries e on e.id = m.winner_entry
                   where m.event_id = '33333333-0000-4000-a000-000000000005' and m.status = 'bye' and e.seed = 1),
          'top seed receives a bye');
select is((select e.seed from public.matches m join public.entries e on e.id = m.entry_a
            where m.event_id = '33333333-0000-4000-a000-000000000005' and m.round = 2 and m.position = 1),
          1::smallint, 'seed 1 already advanced to round 2, top half');
select is((select e.seed from public.matches m join public.entries e on e.id = m.entry_a
            where m.event_id = '33333333-0000-4000-a000-000000000005' and m.round = 2 and m.position = 2),
          2::smallint, 'seed 2 placed in the bottom half');
select is((select count(*)::int from public.matches where event_id = '33333333-0000-4000-a000-000000000005'
             and round = 2 and status = 'scheduled'), 1, 'round-2 match between two bye winners is ready');

-- KO with 8 entries
select is((select count(*)::int from public.generate_draw('33333333-0000-4000-a000-000000000008')), 7, '8 entries -> 7 matches');
select is((select count(*)::int from public.matches where event_id = '33333333-0000-4000-a000-000000000008'
             and status = 'scheduled'), 4, 'four first-round matches, no byes');

-- Round robin with 5 entries -> C(5,2) = 10 matches, every pair once
select is((select count(*)::int from public.generate_draw('33333333-0000-4000-a000-000000000009')), 10,
          'round robin: 10 matches for 5 entries');
select is((select count(*)::int from (
             select least(entry_a, entry_b), greatest(entry_a, entry_b) from public.matches
              where event_id = '33333333-0000-4000-a000-000000000009' group by 1, 2) x), 10,
          'every pair meets exactly once');

select * from finish();
rollback;
