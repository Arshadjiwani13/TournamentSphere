begin;
\ir _helpers.psql
select plan(12);

select tests.create_user('77777777-0000-4000-8000-000000000001', '919700000001', 'Organizer', 'male', null, '{player,organizer}');
select tests.create_user('77777777-0000-4000-8000-000000000002', '919700000002', 'Omkar Scorer', 'male');
select tests.create_user('77777777-0000-4000-8000-000000000003', '919700000003', 'Outsider', 'male');
insert into public.tournaments (id, organizer_id, name, venue_id, start_date, end_date, status) values
  ('77777777-0000-4000-9000-000000000001', '77777777-0000-4000-8000-000000000001', 'Score UI Cup',
   '00000000-0000-4000-b000-000000000001', current_date + 1, current_date + 2, 'registration_closed');
insert into public.tournament_staff (tournament_id, user_id, role)
values ('77777777-0000-4000-9000-000000000001', '77777777-0000-4000-8000-000000000002', 'scorer');
insert into public.tournament_events (id, tournament_id, category, name, scoring_preset) values
  ('77777777-0000-4000-a000-000000000001', '77777777-0000-4000-9000-000000000001', 'OS', 'Open Singles', '3x15');
do $$
declare i int; v uuid; names text[] := array['Arjun Mehta','Rohan Kulkarni','Vikram Shah','Neel Joshi'];
begin
  for i in 1..4 loop
    v := ('77777777-0000-4000-8000-0000000001' || lpad(i::text, 2, '0'))::uuid;
    perform tests.create_user(v, '91970000010' || i, names[i], 'male');
    insert into public.entries (event_id, player1_id, created_by, status, seed)
    values ('77777777-0000-4000-a000-000000000001', v, v, 'confirmed', i);
  end loop;
end $$;

select tests.login('77777777-0000-4000-8000-000000000001');
select count(*) from public.generate_draw('77777777-0000-4000-a000-000000000001');
create temp table ids as
select (select id from public.matches where event_id = '77777777-0000-4000-a000-000000000001' and round = 1 and position = 1) as sf1,
       (select id from public.matches where event_id = '77777777-0000-4000-a000-000000000001' and round = 2) as fin;
grant select on ids to anon, authenticated;
select public.assign_court((select sf1 from ids), '3');

select is(public.round_label('knockout', 3, 3), 'Final', 'round label: final');
select is(public.round_label('knockout', 2, 3), 'Semi-final', 'round label: semi-final');
select is(public.round_label('round_robin', 2, 5), 'Round 2', 'round label: round robin');

-- scorer
select tests.login('77777777-0000-4000-8000-000000000002');
select is((select count(*)::int from public.scorer_matches()), 3, 'scorer sees all 3 matches of their tournament');
select is((select status::text from public.scorer_matches() limit 1), 'scheduled', 'ready matches before waiting ones');
select is((select status::text from public.scorer_matches() offset 2 limit 1), 'pending', 'final waits for semi results');
select public.start_match((select sf1 from ids), 'a');
select is((select side_a || ' v ' || side_b || ' · ' || round_label || ' · court ' || court from public.scorer_matches() limit 1),
          'Arjun Mehta v Neel Joshi · Semi-final · court 3', 'live match first, with names, round and court');

create temp table st as select public.match_state((select sf1 from ids)) as j;
grant select on st to anon, authenticated;
select is((select j ->> 'tournament_name' from st), 'Score UI Cup', 'match state has tournament name');
select is((select (j ->> 'can_score')::boolean from st), true, 'match state says the scorer can score');
select is((select j #>> '{scoring,points_to_win}' from st), '15', 'match state carries the scoring rules');

-- outsider and public
select tests.login('77777777-0000-4000-8000-000000000003');
select is((select count(*)::int from public.scorer_matches()), 0, 'outsiders have no matches to score');
select tests.login(null);
select is((public.match_state((select sf1 from ids)) ->> 'can_score')::boolean, false, 'spectators get a read-only state');

select * from finish();
rollback;
