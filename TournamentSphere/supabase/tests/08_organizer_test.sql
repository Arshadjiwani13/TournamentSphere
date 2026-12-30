begin;
\ir _helpers.psql
select plan(18);

select tests.create_user('88888888-0000-4000-8000-000000000001', '919800000001', 'Priya Organizer', 'female', null, '{player,organizer}');
select tests.create_user('88888888-0000-4000-8000-000000000002', '919800000002', 'Co Organizer', 'male', null, '{player}');
select tests.create_user('88888888-0000-4000-8000-000000000003', '919800000003', 'Omkar Scorer', 'male', null, '{player}');
select tests.create_user('88888888-0000-4000-8000-000000000004', '919800000004', 'Stranger', 'male', null, '{player}');
select tests.create_user('88888888-0000-4000-8000-000000000011', '919800000011', 'Arjun Mehta', 'male', '1995-01-01');
select tests.create_user('88888888-0000-4000-8000-000000000012', '919800000012', 'Neel Joshi', 'male', '1995-01-01');
insert into public.organizer_payout_accounts (organizer_id, legal_name, upi_vpa, kyc_status)
values ('88888888-0000-4000-8000-000000000001', 'Priya Sports', 'priya@okbank', 'verified');
insert into public.tournaments (id, organizer_id, name, venue_id, start_date, end_date, status) values
  ('88888888-0000-4000-9000-000000000001', '88888888-0000-4000-8000-000000000001', 'Organizer Cup',
   '00000000-0000-4000-b000-000000000001', current_date + 10, current_date + 11, 'registration_open');
insert into public.tournament_events (id, tournament_id, category, name, entry_fee_paise) values
  ('88888888-0000-4000-a000-000000000001', '88888888-0000-4000-9000-000000000001', 'MS', 'MS Open', 50000);
insert into public.tournament_staff (tournament_id, user_id, role)
values ('88888888-0000-4000-9000-000000000001', '88888888-0000-4000-8000-000000000002', 'co_organizer');

-- two entries; one paid through the payment functions (ledger rows)
select tests.login('88888888-0000-4000-8000-000000000011');
create temp table e1 as select (public.register_entry('88888888-0000-4000-a000-000000000001')).id as id;
select tests.login('88888888-0000-4000-8000-000000000012');
select public.register_entry('88888888-0000-4000-a000-000000000001');
reset role;
select public.record_payment_order((select id from e1), '88888888-0000-4000-8000-000000000011', 'order_ORG1', 50000);
select public.apply_payment_captured('order_ORG1', 'pay_ORG1', 50000, 'upi');

-- ---------------- my tournaments
select tests.login('88888888-0000-4000-8000-000000000001');
select results_eq($$select name, confirmed, pending, role from public.my_organized_tournaments()$$,
                  $$values ('Organizer Cup', 1, 1, 'organizer')$$, 'organizer sees own tournament with entry counts');
select tests.login('88888888-0000-4000-8000-000000000002');
select is((select role from public.my_organized_tournaments()), 'co_organizer', 'co-organizer sees it too');
select tests.login('88888888-0000-4000-8000-000000000004');
select is((select count(*)::int from public.my_organized_tournaments()), 0, 'strangers see nothing');

-- ---------------- management view
select tests.login('88888888-0000-4000-8000-000000000001');
create temp table a as select public.tournament_admin('88888888-0000-4000-9000-000000000001') as j;
grant select on a to authenticated;
select is((select j ->> 'kyc_status' from a), 'verified', 'payout KYC status shown');
select is((select (j ->> 'needs_kyc')::boolean from a), true, 'paid event flagged as needing KYC');
select is((select jsonb_array_length(j #> '{events,0,entries}') from a), 2, 'both entries listed');
select is((select j #>> '{events,0,entries,0,phones,0}' from a), '919800000011', 'organizer gets player phone numbers');
select is((select (j #>> '{money,collected}')::int from a), 50000, 'money: collected');
select is((select (j #>> '{money,organizer_payable}')::int from a), 47050, 'money: payable after 5% fee and GST');
select is((select j #>> '{staff,0,name}' from a), 'Co Organizer', 'staff listed by name');

select tests.login('88888888-0000-4000-8000-000000000003');
select throws_ok($$select public.tournament_admin('88888888-0000-4000-9000-000000000001')$$, '42501', null,
                 'non-managers cannot open the management view (it has phone numbers)');

-- ---------------- staff by phone
select tests.login('88888888-0000-4000-8000-000000000001');
select is(public.add_staff_by_phone('88888888-0000-4000-9000-000000000001', '+91 98000 00003') ->> 'name', 'Omkar Scorer',
          'organizer adds a scorer by phone');
select tests.login('88888888-0000-4000-8000-000000000003');
select ok(public.can_score_tournament('88888888-0000-4000-9000-000000000001'), 'the new scorer can now score');
select tests.login('88888888-0000-4000-8000-000000000001');
select throws_like($$select public.add_staff_by_phone('88888888-0000-4000-9000-000000000001', '9123456789')$$,
                   'PLAYER_NOT_FOUND%', 'unknown number explained');
select is(public.add_staff_by_phone('88888888-0000-4000-9000-000000000001', '9800000003', 'co_organizer') ->> 'role',
          'co_organizer', 'role can be changed');
select tests.login('88888888-0000-4000-8000-000000000002');
select throws_ok($$select public.add_staff_by_phone('88888888-0000-4000-9000-000000000001', '9800000004')$$, '42501', null,
                 'co-organizers cannot change staff');

-- regression: create with RETURNING, as the app does
select tests.login('88888888-0000-4000-8000-000000000001');
select lives_ok($$insert into public.tournaments (name, venue_id, start_date, end_date)
                  values ('Returning Cup', '00000000-0000-4000-b000-000000000001', current_date + 20, current_date + 20) returning id$$,
                'organizer can create a draft and read its id back');
select tests.login('88888888-0000-4000-8000-000000000004');
select is((select count(*)::int from public.tournaments where name = 'Returning Cup'), 0, 'the new draft stays private');

select * from finish();
rollback;
