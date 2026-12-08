-- =============================================================================
-- Payments, organizer payout KYC, webhook idempotency, double-entry ledger.
--
-- Design notes
--  * The platform never holds funds itself: entry fees are collected through a
--    licensed Payment Aggregator (Razorpay) and split to the organizer's linked
--    account (Razorpay Route). This table set only mirrors that state.
--  * UPI Collect is retired for merchant payments (NPCI); clients use Razorpay
--    Checkout with UPI Intent (mobile) / QR (web).
--  * Only masked identifiers are stored (PAN/bank last 4): full KYC documents
--    stay with the Payment Aggregator (data minimisation, DPDP Act 2023).
-- =============================================================================

create type public.kyc_status     as enum ('not_started', 'pending', 'verified', 'rejected');
create type public.payment_status as enum ('created', 'captured', 'failed', 'refunded', 'partially_refunded');
create type public.refund_status  as enum ('requested', 'processing', 'processed', 'failed');
create type public.ledger_account as enum ('player_payment', 'platform_fee', 'platform_fee_gst',
                                           'organizer_payable', 'refund');

create table public.organizer_payout_accounts (
  organizer_id         uuid primary key references public.profiles (id) on delete cascade,
  legal_name           text not null check (char_length(legal_name) between 2 and 120),
  pan_last4            char(4) check (pan_last4 ~ '^[0-9]{3}[A-Z]$'),
  upi_vpa              text check (upi_vpa ~ '^[a-zA-Z0-9._-]{2,255}@[a-zA-Z]{2,64}$'),
  bank_account_last4   char(4) check (bank_account_last4 ~ '^[0-9]{4}$'),
  ifsc                 text check (ifsc ~ '^[A-Z]{4}0[A-Z0-9]{6}$'),
  gstin                text check (gstin ~ '^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$'),
  provider_account_id  text,             -- Razorpay Route linked account id (acc_...)
  kyc_status           public.kyc_status not null default 'pending',
  kyc_reviewed_by      uuid references public.profiles (id),
  kyc_reviewed_at      timestamptz,
  kyc_notes            text,
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now(),
  check (upi_vpa is not null or (bank_account_last4 is not null and ifsc is not null))
);
create trigger payout_accounts_updated_at before update on public.organizer_payout_accounts
  for each row execute function public.tg_set_updated_at();

create table public.payments (
  id                   uuid primary key default gen_random_uuid(),
  entry_id             uuid not null references public.entries (id),
  payer_id             uuid not null references public.profiles (id),
  tournament_id        uuid not null references public.tournaments (id),
  amount_paise         integer not null check (amount_paise > 0),
  currency             char(3) not null default 'INR',
  provider             text not null default 'razorpay',
  provider_order_id    text not null unique,
  provider_payment_id  text unique,
  status               public.payment_status not null default 'created',
  method               text,
  failure_reason       text,
  needs_review         boolean not null default false,
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now(),
  captured_at          timestamptz
);
create index payments_entry_idx on public.payments (entry_id);
create index payments_tournament_idx on public.payments (tournament_id, status);
-- at most one live (created/captured) payment per entry
create unique index payments_one_live_per_entry on public.payments (entry_id)
  where status in ('created', 'captured');
create trigger payments_updated_at before update on public.payments
  for each row execute function public.tg_set_updated_at();

create table public.refunds (
  id                  uuid primary key default gen_random_uuid(),
  payment_id          uuid not null references public.payments (id),
  amount_paise        integer not null check (amount_paise > 0),
  status              public.refund_status not null default 'requested',
  reason              text not null,
  provider_refund_id  text unique,
  requested_by        uuid references public.profiles (id),
  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now()
);
create index refunds_payment_idx on public.refunds (payment_id);
create trigger refunds_updated_at before update on public.refunds
  for each row execute function public.tg_set_updated_at();

-- Every provider webhook is stored once (idempotency key = provider event id).
create table public.webhook_events (
  provider      text not null,
  event_id      text not null,
  event_type    text not null,
  payload       jsonb not null,
  received_at   timestamptz not null default now(),
  processed_at  timestamptz,
  result        text,
  primary key (provider, event_id)
);

-- Double-entry ledger: for every payment the rows sum to zero.
--   +amount  player_payment      (cash received via PA)
--   -fee     platform_fee        (platform revenue)
--   -gst     platform_fee_gst    (GST on platform fee; rate configurable)
--   -rest    organizer_payable   (owed to organizer, settled via Route)
create table public.ledger_entries (
  id             bigint generated always as identity primary key,
  tournament_id  uuid not null references public.tournaments (id),
  payment_id     uuid references public.payments (id),
  refund_id      uuid references public.refunds (id),
  account        public.ledger_account not null,
  amount_paise   bigint not null,
  memo           text,
  created_at     timestamptz not null default now()
);
create index ledger_tournament_idx on public.ledger_entries (tournament_id, account);
create index ledger_payment_idx on public.ledger_entries (payment_id);

-- Platform-level settings (GST rate on platform fee etc.)
create table public.platform_settings (
  key         text primary key,
  value       jsonb not null,
  updated_at  timestamptz not null default now()
);
insert into public.platform_settings (key, value) values
  ('platform_fee_gst_bps', '1800'),      -- 18% GST on platform services; confirm with tax advisor
  ('payment_hold_minutes', '30');         -- how long an unpaid entry keeps its slot
