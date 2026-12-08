begin;
\ir _helpers.psql
select plan(25);

-- users
select tests.create_user('22222222-0000-4000-8000-000000000001', '920000000001', 'Organizer', 'male', null, '{player,organizer}');
select tests.create_user('22222222-0000-4000-8000-000000000002', '920000000002', 'Admin', null, null, '{player,admin}');
select tests.create_user('22222222-0000-4000-8000-000000000011', '920000000011', 'Arjun', 'male', '2000-05-01');
select tests.create_user('22222222-0000-4000-8000-000000000012', '920000000012', 'Bhavna', 'female', '2001-06-01');
select tests.create_user('22222222-0000-4000-8000-000000000013', '920000000013', 'Chetan', 'male', '2010-03-01');
select tests.create_user('22222222-0000-4000-8000-000000000014', '920000000014', 'Deepak', 'male', '1999-01-01');
select tests.create_user('22222222-0000-4000-8000-000000000015', '920000000015', 'Esha', null, null);

-- organizer builds a tournament through the API
select tests.login('22222222-0000-4000-8000-000000000001');
insert into public.tournaments (id, name, venue_id, start_date, end_date)
values ('22222222-0000-4000-9000-000000000001', 'Reg Test Open', '00000000-0000-4000-b000-000000000001',
        current_date + 30, current_date + 31);
insert into public.tournament_events (id, tournament_id, category, name, max_entries, entry_fee_paise, scoring_preset)
values ('22222222-0000-4000-a000-000000000001', '22222222-0000-4000-9000-000000000001', 'MS', 'MS Open', 2, 50000, '3x21'),
       ('22222222-0000-4000-a000-000000000002', '22222222-0000-4000-9000-000000000001', 'XD', 'XD Open', 8, 0, '3x15');
insert into public.tournament_events (id, tournament_id, category, name, max_entries, max_age, age_reference_date)
values ('22222222-0000-4000-a000-000000000003', '22222222-0000-4000-9000-000000000001', 'MS', 'MS U-19', 8, 18, current_date);

select is((select scoring ->> 'points_to_win' from public.tournament_events where id = '22222222-0000-4000-a000-000000000001'),
          '21', 'scoring preset resolved from the badminton plugin');
select throws_ok($$insert into public.tournament_events (tournament_id, category, name, scoring_preset)
                   values ('22222222-0000-4000-9000-000000000001', 'MS', 'Bad preset', '5x11')$$,
                 '22023', null, 'unknown scoring preset rejected');
select throws_ok($$insert into public.tournaments (name, start_date, end_date) values ('Backwards', current_date + 5, current_date + 1)$$,
                 '23514', null, 'end date before start date rejected');

-- KYC gate
select throws_like($$select public.open_registration('22222222-0000-4000-9000-000000000001')$$,
                   'KYC_REQUIRED%', 'paid events need verified payout KYC');
insert into public.organizer_payout_accounts (organizer_id, legal_name, upi_vpa)
values (auth.uid(), 'Organizer Sports LLP', 'organizer@okbank');
select is((select kyc_status::text from public.organizer_payout_accounts where organizer_id = auth.uid()),
          'pending', 'new payout account starts pending');

-- someone else cannot open it
select tests.login('22222222-0000-4000-8000-000000000011');
select throws_ok($$select public.open_registration('22222222-0000-4000-9000-000000000001')$$,
                 '42501', null, 'only managers can open registration');

-- admin verifies KYC, organizer opens registration
select tests.login('22222222-0000-4000-8000-000000000002');
select is((public.admin_set_kyc_status('22222222-0000-4000-8000-000000000001', 'verified')).kyc_status::text,
          'verified', 'admin verifies KYC');
select tests.login('22222222-0000-4000-8000-000000000001');
select is((public.open_registration('22222222-0000-4000-9000-000000000001')).status::text,
          'registration_open', 'registration opens after KYC');

-- registrations
select tests.login('22222222-0000-4000-8000-000000000011');   -- Arjun (male, 25)
select is((public.register_entry('22222222-0000-4000-a000-000000000001')).status::text,
          'pending_payment', 'paid event: entry holds a slot pending payment');
select ok((select payment_due_at > now() from public.entries
            where player1_id = auth.uid() and event_id = '22222222-0000-4000-a000-000000000001'),
          'payment hold has a due time');
select throws_like($$select public.register_entry('22222222-0000-4000-a000-000000000001')$$,
                   'ALREADY_REGISTERED%', 'duplicate registration rejected');
select throws_like($$select public.register_entry('22222222-0000-4000-a000-000000000002')$$,
                   'PARTNER_REQUIRED%', 'doubles requires a partner');
select throws_like($$select public.register_entry('22222222-0000-4000-a000-000000000002', '22222222-0000-4000-8000-000000000014')$$,
                   'INELIGIBLE: mixed%', 'mixed doubles needs one man and one woman');
select is((public.register_entry('22222222-0000-4000-a000-000000000002', '22222222-0000-4000-8000-000000000012')).status::text,
          'confirmed', 'free event: confirmed immediately');
select throws_like($$select public.register_entry('22222222-0000-4000-a000-000000000003')$$,
                   'INELIGIBLE: age%', 'age limit enforced (U-19)');

select tests.login('22222222-0000-4000-8000-000000000012');   -- Bhavna (female)
select throws_like($$select public.register_entry('22222222-0000-4000-a000-000000000001')$$,
                   'INELIGIBLE%', 'men''s singles rejects female players');

select tests.login('22222222-0000-4000-8000-000000000015');   -- Esha (no gender)
select throws_like($$select public.register_entry('22222222-0000-4000-a000-000000000001')$$,
                   'PROFILE_INCOMPLETE%', 'gender required for gendered events');

select tests.login('22222222-0000-4000-8000-000000000013');   -- Chetan (16)
select is((public.register_entry('22222222-0000-4000-a000-000000000003')).status::text,
          'confirmed', 'U-19 player accepted');
select is((public.register_entry('22222222-0000-4000-a000-000000000001')).status::text,
          'pending_payment', 'second MS slot taken');

select tests.login('22222222-0000-4000-8000-000000000014');   -- Deepak
select is((public.register_entry('22222222-0000-4000-a000-000000000001')).status::text,
          'waitlisted', 'event full: waitlisted');

-- Arjun withdraws -> Deepak promoted
select tests.login('22222222-0000-4000-8000-000000000011');
select is((public.withdraw_entry((select id from public.entries where player1_id = auth.uid()
                                   and event_id = '22222222-0000-4000-a000-000000000001'))).status::text,
          'withdrawn', 'player withdraws');
select is((select count(*)::int from public.entries where player1_id = '22222222-0000-4000-8000-000000000014'),
          0, 'RLS hides other players'' unconfirmed entries');
reset role;
select is((select status::text from public.entries where player1_id = '22222222-0000-4000-8000-000000000014'),
          'pending_payment', 'waitlist promoted into the free slot');

-- expired hold releases the slot
update public.entries set payment_due_at = now() - interval '1 minute'
 where player1_id = '22222222-0000-4000-8000-000000000013' and event_id = '22222222-0000-4000-a000-000000000001';
select is(public.expire_unpaid_entries(), 1, 'cron expires unpaid holds');

-- organizer sees contacts, a player does not
select tests.login('22222222-0000-4000-8000-000000000001');
select is((select count(*)::int from public.event_entry_contacts('22222222-0000-4000-a000-000000000002')),
          2, 'organizer gets contact numbers for a doubles entry (2 players)');

select * from finish();
rollback;
