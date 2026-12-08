-- =============================================================================
-- Payment state transitions. Called only by Edge Functions (service_role).
-- =============================================================================

-- Validates an entry is payable by the caller and returns what to charge.
-- Called by the create-payment-order function with the user's JWT.
create or replace function public.prepare_entry_payment(p_entry uuid)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  e   public.entries;
  ev  public.tournament_events;
  t   public.tournaments;
  p   public.payments;
begin
  select * into e from public.entries where id = p_entry;
  if not found then raise exception 'NOT_FOUND: entry' using errcode = 'P0002'; end if;
  if auth.uid() is null or auth.uid() <> e.created_by then
    raise exception 'FORBIDDEN' using errcode = '42501';
  end if;
  if e.status <> 'pending_payment' then
    raise exception 'NOT_PAYABLE: entry is %', e.status using errcode = '55000';
  end if;
  if e.payment_due_at < now() then
    raise exception 'PAYMENT_WINDOW_EXPIRED' using errcode = '55000';
  end if;
  select * into ev from public.tournament_events where id = e.event_id;
  select * into t from public.tournaments where id = ev.tournament_id;

  select * into p from public.payments where entry_id = p_entry and status = 'created';

  return jsonb_build_object(
    'entry_id', e.id, 'tournament_id', t.id, 'payer_id', auth.uid(),
    'amount_paise', ev.entry_fee_paise, 'currency', t.currency,
    'description', t.name || ' — ' || ev.name,
    'payment_due_at', e.payment_due_at,
    'existing_order_id', p.provider_order_id,
    'existing_amount_paise', p.amount_paise);
end $$;

create or replace function public.record_payment_order(p_entry uuid, p_payer uuid,
                                                       p_order_id text, p_amount_paise int)
returns public.payments language plpgsql security definer set search_path = public as $$
declare
  ev  public.tournament_events;
  e   public.entries;
  p   public.payments;
begin
  select * into e from public.entries where id = p_entry;
  select * into ev from public.tournament_events where id = e.event_id;
  if p_amount_paise <> ev.entry_fee_paise then
    raise exception 'AMOUNT_MISMATCH' using errcode = '22023';
  end if;
  insert into public.payments (entry_id, payer_id, tournament_id, amount_paise, provider_order_id)
  values (p_entry, p_payer, ev.tournament_id, p_amount_paise, p_order_id)
  returning * into p;
  return p;
end $$;

-- payment.captured. Idempotent: a second call for the same order is a no-op.
create or replace function public.apply_payment_captured(p_order_id text, p_payment_id text,
                                                         p_amount_paise int, p_method text default null)
returns text language plpgsql security definer set search_path = public as $$
declare
  p        public.payments;
  e        public.entries;
  ev       public.tournament_events;
  t        public.tournaments;
  v_fee    bigint;
  v_gst    bigint;
  v_gstbps int;
  v_active int;
begin
  select * into p from public.payments where provider_order_id = p_order_id for update;
  if not found then
    return 'unknown_order';
  end if;
  if p.status = 'captured' then
    return 'duplicate';
  end if;
  if p_amount_paise <> p.amount_paise then
    update public.payments set needs_review = true,
           failure_reason = format('amount mismatch: expected %s got %s', p.amount_paise, p_amount_paise)
     where id = p.id;
    return 'amount_mismatch';
  end if;

  update public.payments
     set status = 'captured', provider_payment_id = p_payment_id, method = p_method,
         captured_at = now(), failure_reason = null
   where id = p.id returning * into p;

  select * into e from public.entries where id = p.entry_id for update;
  select * into ev from public.tournament_events where id = e.event_id for update;
  select * into t from public.tournaments where id = ev.tournament_id;

  -- Ledger (sums to zero per payment)
  select (value #>> '{}')::int into v_gstbps from public.platform_settings where key = 'platform_fee_gst_bps';
  v_fee := round(p.amount_paise * t.platform_fee_bps / 10000.0);
  v_gst := round(v_fee * coalesce(v_gstbps, 0) / 10000.0);
  insert into public.ledger_entries (tournament_id, payment_id, account, amount_paise, memo) values
    (t.id, p.id, 'player_payment',     p.amount_paise,                   'entry fee received'),
    (t.id, p.id, 'platform_fee',       -v_fee,                           'platform commission'),
    (t.id, p.id, 'platform_fee_gst',   -v_gst,                           'GST on platform commission'),
    (t.id, p.id, 'organizer_payable',  -(p.amount_paise - v_fee - v_gst), 'due to organizer');

  if e.status = 'pending_payment' then
    update public.entries set status = 'confirmed', payment_due_at = null where id = e.id;
    return 'confirmed';
  end if;

  -- Late payment (hold expired/withdrawn): confirm if a slot is still free, else refund.
  select count(*) into v_active from public.entries
   where event_id = ev.id and status in ('pending_payment', 'confirmed');
  if e.status = 'expired' and t.status = 'registration_open' and ev.status = 'open'
     and v_active < ev.max_entries
     and not exists (select 1 from public.entries x
                      where x.event_id = ev.id and x.id <> e.id
                        and x.status in ('pending_payment', 'confirmed', 'waitlisted')
                        and (x.player1_id in (e.player1_id, e.player2_id)
                             or x.player2_id in (e.player1_id, e.player2_id))) then
    update public.entries set status = 'confirmed', payment_due_at = null where id = e.id;
    return 'confirmed_late';
  end if;

  insert into public.refunds (payment_id, amount_paise, reason)
  values (p.id, p.amount_paise, 'payment received after entry was ' || e.status);
  return 'refund_requested';
end $$;

create or replace function public.apply_payment_failed(p_order_id text, p_payment_id text, p_reason text)
returns text language plpgsql security definer set search_path = public as $$
declare p public.payments;
begin
  select * into p from public.payments where provider_order_id = p_order_id for update;
  if not found then return 'unknown_order'; end if;
  if p.status <> 'created' then return 'ignored'; end if;
  -- A failed attempt keeps the order open: the user may retry within the hold window.
  update public.payments set failure_reason = left(p_reason, 500) where id = p.id;
  return 'noted';
end $$;

create or replace function public.apply_refund_processed(p_payment_id text, p_refund_id text, p_amount_paise int)
returns text language plpgsql security definer set search_path = public as $$
declare
  p  public.payments;
  r  public.refunds;
begin
  select * into p from public.payments where provider_payment_id = p_payment_id for update;
  if not found then return 'unknown_payment'; end if;
  if exists (select 1 from public.refunds where provider_refund_id = p_refund_id and status = 'processed') then
    return 'duplicate';
  end if;
  select * into r from public.refunds
   where payment_id = p.id and status in ('requested', 'processing') order by created_at limit 1 for update;
  if not found then
    insert into public.refunds (payment_id, amount_paise, reason, status, provider_refund_id)
    values (p.id, p_amount_paise, 'refund initiated at provider', 'processed', p_refund_id)
    returning * into r;
  else
    update public.refunds set status = 'processed', provider_refund_id = p_refund_id,
           amount_paise = p_amount_paise where id = r.id returning * into r;
  end if;
  update public.payments
     set status = case when p_amount_paise >= p.amount_paise then 'refunded'::public.payment_status
                       else 'partially_refunded'::public.payment_status end
   where id = p.id;
  -- Refunds reverse the organizer payable first (platform fee reversal is a policy decision).
  insert into public.ledger_entries (tournament_id, payment_id, refund_id, account, amount_paise, memo) values
    (p.tournament_id, p.id, r.id, 'refund',            -p_amount_paise, 'refund paid to player'),
    (p.tournament_id, p.id, r.id, 'organizer_payable',  p_amount_paise, 'refund charged to organizer');
  return 'processed';
end $$;
