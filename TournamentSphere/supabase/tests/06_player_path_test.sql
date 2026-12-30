begin;
\ir _helpers.psql
select plan(18);

select tests.create_user('66666666-0000-4000-8000-000000000001', '919600000001', 'Organizer', 'male', null, '{player,organizer}');
select tests.create_user('66666666-0000-4000-8000-000000000011', '919600000011', 'Arjun', 'male', '1995-01-01');
select tests.create_user('66666666-0000-4000-8000-000000000012', '919600000012', 'Bhavna', 'female', '1996-01-01');
select tests.create_user('66666666-0000-4000-8000-000000000013', '919600000013', 'Chetan', 'male', '1997-01-01');
insert into public.organizer_payout_accounts (organizer_id, legal_name, upi_vpa, kyc_status)
values ('66666666-0000-4000-8000-000000000001', 'Org', 'org@okbank', 'verified');
insert into public.tournaments (id, organizer_id, name, description, venue_id, start_date, end_date, status) values
  ('66666666-0000-4000-9000-000000000001', '66666666-0000-4000-8000-000000000001', 'Player Path Open', 'desc',
   '00000000-0000-4000-b000-000000000001', current_date + 20, current_date + 21, 'registration_open'),
  ('66666666-0000-4000-9000-000000000002', '66666666-0000-4000-8000-000000000001', 'Hidden Draft',  null,
   '00000000-0000-4000-b000-000000000001', current_date + 20, current_date + 21, 'draft');
insert into public.tournament_events (id, tournament_id, category, name, max_entries, entry_fee_paise, created_at) values
  ('66666666-0000-4000-a000-000000000001', '66666666-0000-4000-9000-000000000001', 'MS', 'MS Open', 2, 50000, now()),
  ('66666666-0000-4000-a000-000000000002', '66666666-0000-4000-9000-000000000001', 'XD', 'XD Open', 8, 0, now() + interval '1 s');

-- ---------------- tournament_details (anon) ----------------
select tests.login(null);
create temp table d0 as select public.tournament_details('66666666-0000-4000-9000-000000000001') as j;
grant select on d0 to anon, authenticated;
select is((select j #>> '{tournament,name}' from d0), 'Player Path Open', 'anon gets tournament details');
select is((select j #>> '{tournament,organizer_name}' from d0), 'Organizer', 'organizer name included');
select is((select (j #>> '{venue,lat}')::numeric(8,4) from d0), 18.5515, 'venue latitude for maps');
select is((select jsonb_array_length(j -> 'events') from d0), 2, 'both events listed');
select is((select j #>> '{events,0,scoring_label}' from d0), 'Best of 3 games to 15 (BWF standard from 4 Jan 2027)',
          'scoring explained in plain words');
select is((select (j #>> '{events,1,players}')::int from d0), 2, 'XD needs 2 players');
select is((select j #>> '{events,1,gender_rule}' from d0), 'mixed', 'XD gender rule exposed for the form');
select throws_ok($$select public.tournament_details('66666666-0000-4000-9000-000000000002')$$, 'P0002', null,
                 'draft tournaments are not found for the public');

-- ---------------- registration reflected in availability ----------------
select tests.login('66666666-0000-4000-8000-000000000011');
select public.register_entry('66666666-0000-4000-a000-000000000001');
create temp table d1 as select public.tournament_details('66666666-0000-4000-9000-000000000001') as j;
grant select on d1 to anon, authenticated;
select is((select (j #>> '{events,0,held}')::int from d1), 1, 'unpaid hold counted');
select is((select (j #>> '{events,0,spots_left}')::int from d1), 1, 'spots left = capacity - confirmed - held');
select is((select jsonb_array_length(j -> 'my_entries') from d1), 1, 'player sees own entry on the details screen');
select is((select (j #>> '{my_entries,0,can_pay}')::boolean from d1), true, 'creator can pay');

-- ---------------- partner lookup ----------------
select is((select full_name from public.find_player_by_phone('+91 96000 00012')), 'Bhavna', 'partner found by formatted number');
select is((select count(*)::int from public.find_player_by_phone('919600000011')), 0, 'own number returns nothing');
select throws_like($$select * from public.find_player_by_phone('123')$$, 'INVALID_PHONE%', 'malformed number rejected');

-- doubles with partner; partner sees it in my_entries
select public.register_entry('66666666-0000-4000-a000-000000000002',
                             (select id from public.find_player_by_phone('9600000012')));
select tests.login('66666666-0000-4000-8000-000000000012');
select results_eq($$select event_name, partner_name, can_pay, status::text from public.my_entries()$$,
                  $$values ('XD Open', 'Arjun', false, 'confirmed')$$,
                  'partner sees the doubles entry with partner name; only the creator pays');

-- outsiders
select tests.login('66666666-0000-4000-8000-000000000013');
select is((select count(*)::int from public.my_entries()), 0, 'my_entries is private to the player');
select tests.login(null);
select throws_ok($$select * from public.find_player_by_phone('9600000012')$$, '42501', null, 'anon cannot look up phones');

select * from finish();
rollback;
