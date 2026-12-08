begin;
\ir _helpers.psql
select plan(17);

select tests.create_user('55555555-0000-4000-8000-000000000001', '950000000001', 'Organizer', 'male', null, '{player,organizer}');
select tests.create_user('55555555-0000-4000-8000-000000000011', '950000000011', 'Payer One', 'male');
select tests.create_user('55555555-0000-4000-8000-000000000012', '950000000012', 'Payer Two', 'male');
select tests.create_user('55555555-0000-4000-8000-000000000013', '950000000013', 'Payer Three', 'male');
insert into public.organizer_payout_accounts (organizer_id, legal_name, upi_vpa, kyc_status)
values ('55555555-0000-4000-8000-000000000001', 'Org', 'org@okbank', 'verified');
insert into public.tournaments (id, organizer_id, name, venue_id, start_date, end_date, status)
values ('55555555-0000-4000-9000-000000000001', '55555555-0000-4000-8000-000000000001', 'Pay Test',
        '00000000-0000-4000-b000-000000000001', current_date + 20, current_date + 21, 'registration_open');
insert into public.tournament_events (id, tournament_id, category, name, max_entries, entry_fee_paise)
values ('55555555-0000-4000-a000-000000000001', '55555555-0000-4000-9000-000000000001', 'MS', 'MS', 2, 50000);

-- Payer One registers and prepares a payment
select tests.login('55555555-0000-4000-8000-000000000011');
create temp table e1 as select (public.register_entry('55555555-0000-4000-a000-000000000001')).id as id;
grant select on e1 to authenticated;
select is((public.prepare_entry_payment((select id from e1)) ->> 'amount_paise')::int, 50000,
          'amount comes from the event fee');

select tests.login('55555555-0000-4000-8000-000000000012');
select throws_ok(format('select public.prepare_entry_payment(%L)', (select id from e1)), '42501', null,
                 'another user cannot pay for this entry');

-- Edge-function side (service role)
reset role;
select throws_like(format($$select public.record_payment_order(%L, '55555555-0000-4000-8000-000000000011', 'order_T1', 100)$$,
                          (select id from e1)), 'AMOUNT_MISMATCH%', 'order amount must equal the fee');
select lives_ok(format($$select public.record_payment_order(%L, '55555555-0000-4000-8000-000000000011', 'order_T1', 50000)$$,
                       (select id from e1)), 'order recorded');

select is(public.apply_payment_captured('order_T1', 'pay_T1', 49900, 'upi'), 'amount_mismatch',
          'tampered amount is not accepted');
select is((select needs_review from public.payments where provider_order_id = 'order_T1'), true,
          'mismatch flagged for review');
select is(public.apply_payment_captured('order_T1', 'pay_T1', 50000, 'upi'), 'confirmed', 'capture confirms entry');
select is(public.apply_payment_captured('order_T1', 'pay_T1', 50000, 'upi'), 'duplicate', 'second webhook is a no-op');
select is((select status::text from public.entries where id = (select id from e1)), 'confirmed', 'entry confirmed');

-- Ledger: 5% platform fee = 2500, 18% GST on fee = 450, organizer = 47050, sum = 0
select results_eq(
  $$select account::text, amount_paise from public.ledger_entries
     where payment_id = (select id from public.payments where provider_order_id = 'order_T1') order by id$$,
  $$values ('player_payment', 50000::bigint), ('platform_fee', -2500), ('platform_fee_gst', -450), ('organizer_payable', -47050)$$,
  'ledger split is correct');
select is((select sum(amount_paise)::int from public.ledger_entries
            where payment_id = (select id from public.payments where provider_order_id = 'order_T1')), 0,
          'ledger balances to zero');

-- Late payment after the hold expired, slot still free -> confirmed_late
select tests.login('55555555-0000-4000-8000-000000000012');
create temp table e2 as select (public.register_entry('55555555-0000-4000-a000-000000000001')).id as id;
reset role;
select public.record_payment_order((select id from e2), '55555555-0000-4000-8000-000000000012', 'order_T2', 50000);
update public.entries set status = 'expired', payment_due_at = null where id = (select id from e2);
select is(public.apply_payment_captured('order_T2', 'pay_T2', 50000, 'upi'), 'confirmed_late',
          'late payment confirmed when a slot is free');

-- Late payment when the event is full -> refund requested
select tests.login('55555555-0000-4000-8000-000000000013');
create temp table e3 as select (public.register_entry('55555555-0000-4000-a000-000000000001')).id as id;  -- waitlisted (full)
reset role;
update public.entries set status = 'pending_payment', payment_due_at = now() + interval '5 min' where id = (select id from e3);
select public.record_payment_order((select id from e3), '55555555-0000-4000-8000-000000000013', 'order_T3', 50000);
update public.entries set status = 'expired' where id = (select id from e3);
select is(public.apply_payment_captured('order_T3', 'pay_T3', 50000, 'upi'), 'refund_requested',
          'late payment for a full event becomes a refund request');

-- Refund processed by the provider
select is(public.apply_refund_processed('pay_T3', 'rfnd_T3', 50000), 'processed', 'refund processed');
select is((select status::text from public.payments where provider_order_id = 'order_T3'), 'refunded', 'payment marked refunded');
select is((select sum(amount_paise)::int from public.ledger_entries
            where tournament_id = '55555555-0000-4000-9000-000000000001'), 0, 'tournament ledger still balances');

-- Organizer sees the payments for their tournament; the platform fee is visible to them
select tests.login('55555555-0000-4000-8000-000000000001');
select is((select count(*)::int from public.payments where tournament_id = '55555555-0000-4000-9000-000000000001'),
          3, 'organizer can see payments for own tournament');

select * from finish();
rollback;
