begin;
\ir _helpers.psql
select plan(16);

-- fixtures (as postgres)
select tests.create_user('11111111-0000-4000-8000-000000000001', '910000000001', 'Org One', 'male', null, '{player,organizer}');
select tests.create_user('11111111-0000-4000-8000-000000000002', '910000000002', 'Player Two', 'female');
insert into public.tournaments (id, organizer_id, name, venue_id, start_date, end_date, status)
values ('11111111-0000-4000-9000-000000000001', '11111111-0000-4000-8000-000000000001',
        'Secret Draft Cup', '00000000-0000-4000-b000-000000000001', current_date + 30, current_date + 31, 'draft');

-- 1. RLS is enabled on every table in public
select is(
  (select count(*)::int from pg_class c join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public' and c.relkind = 'r' and not c.relrowsecurity),
  0, 'RLS enabled on all public tables');

-- ---------------- anon ----------------
select tests.login(null);
select ok((select count(*) from public.tournaments where status = 'registration_open') >= 3,
          'anon can list public tournaments');
select is((select count(*)::int from public.tournaments where id = '11111111-0000-4000-9000-000000000001'),
          0, 'anon cannot see draft tournaments');
select throws_ok($$select phone from public.profiles limit 1$$, '42501', null,
                 'anon cannot read phone numbers');
select throws_ok($$insert into public.venues (name, city, location) values ('x', 'y', 'POINT(0 0)')$$,
                 '42501', null, 'anon cannot write');

-- ---------------- player ----------------
reset role;
select tests.login('11111111-0000-4000-8000-000000000002');
select is((select count(*)::int from public.tournaments where id = '11111111-0000-4000-9000-000000000001'),
          0, 'other users cannot see a draft tournament');
select throws_ok($$insert into public.tournaments (name, start_date, end_date) values ('Not allowed', current_date + 5, current_date + 6)$$,
                 '42501', null, 'non-organizer cannot create tournaments');
select throws_ok($$select date_of_birth from public.profiles where id = '11111111-0000-4000-8000-000000000001'$$,
                 '42501', null, 'date of birth is not readable');
select is((public.get_my_profile()).phone, '910000000002', 'user can read own phone via get_my_profile()');
select throws_ok($$update public.profiles set roles = '{admin}' where id = auth.uid()$$,
                 '42501', null, 'users cannot grant themselves roles');
select throws_ok($$select * from public.webhook_events$$, '42501', null, 'webhook log is service-role only');
select throws_ok($$select public.apply_payment_captured('order_x', 'pay_x', 100)$$, '42501', null,
                 'clients cannot call payment state functions');

-- ---------------- organizer ----------------
reset role;
select tests.login('11111111-0000-4000-8000-000000000001');
select is((select count(*)::int from public.tournaments where id = '11111111-0000-4000-9000-000000000001'),
          1, 'organizer sees own draft');
select throws_ok($$update public.tournaments set platform_fee_bps = 0 where id = '11111111-0000-4000-9000-000000000001'$$,
                 '42501', null, 'organizer cannot change platform commission');
select throws_ok($$update public.tournaments set status = 'completed' where id = '11111111-0000-4000-9000-000000000001'$$,
                 '42501', null, 'status changes only through workflow functions');
insert into public.organizer_payout_accounts (organizer_id, legal_name, upi_vpa)
values (auth.uid(), 'Org One Sports', 'orgone@okbank');
select throws_ok($$update public.organizer_payout_accounts set kyc_status = 'verified' where organizer_id = auth.uid()$$,
                 '42501', null, 'organizer cannot self-verify KYC');

select * from finish();
rollback;
