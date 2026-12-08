# TournamentSphere backend (Supabase)

Postgres (with PostGIS), Auth (phone OTP), PostgREST, Realtime and two Edge
Functions. Badminton first; other sports plug in through the `sports` table.

## Run locally

```bash
cd TournamentSphere
cp supabase/.env.example supabase/.env                      # dummy SMS provider values
cp supabase/functions/.env.example supabase/functions/.env  # PAYMENTS_MODE=mock
supabase start -x studio,imgproxy,vector,logflare,supavisor,mailpit
supabase functions serve --env-file supabase/functions/.env   # separate terminal
./supabase/tests/run_all.sh     # reset DB, 100 pgTAP assertions, 49-step E2E
```

Test phone numbers `+91 99990 00001`…`…09` sign in with OTP `123456` (local only).

## Data model

| Table | Purpose |
|---|---|
| `profiles` | 1:1 with `auth.users`; roles `player`/`organizer`/`admin`. Phone, DOB and home location are hidden from other users (column grants). |
| `sports` | Sport plugin: rules (scoring presets, categories), UI component keys, validations. Seeded with badminton. |
| `venues` | PostGIS `geography(Point)` + GiST index for radius search. |
| `tournaments` | Lifecycle `draft → registration_open → registration_closed → in_progress → completed` (or `cancelled`). |
| `tournament_staff` | Co-organizers and scorers per tournament. |
| `tournament_events` | e.g. *Men's Singles U-19*: category (MS/WS/MD/WD/XD/OS/OD), format (knockout/round robin), scoring preset, fee (paise), capacity, age limits. |
| `entries` | Registrations (singles or pairs) with status `pending_payment/confirmed/waitlisted/withdrawn/rejected/expired`, seed, payment hold. |
| `matches`, `match_games`, `rallies` | Bracket tree (`next_match_id`), per-game score, full rally log (audit + undo). |
| `organizer_payout_accounts` | Masked payout details + KYC status (admin-reviewed). |
| `payments`, `refunds`, `webhook_events`, `ledger_entries` | Razorpay orders, idempotent webhook log, double-entry ledger. |

Read models: `tournament_cards`, `match_cards` (security-invoker views).

## API (RPC via PostgREST: `supabase.rpc(name, params)`)

| Function | Who | What |
|---|---|---|
| `become_organizer()` | any user | adds the organizer role |
| `get_my_profile()` | user | own profile incl. private fields |
| `admin_set_kyc_status(organizer, status, notes)` | admin | verify/reject payout KYC |
| `open_registration(t)` / `close_registration(t)` / `cancel_tournament(t, reason)` | managers | lifecycle; opening paid events requires verified KYC; cancelling queues refunds |
| `register_entry(event, partner?)` | player | eligibility (gender/category, age, duplicates), capacity → waitlist, 30-min payment hold |
| `withdraw_entry(entry, reason?)` | player/manager | frees the slot, promotes waitlist, queues refund |
| `set_entry_seed(entry, seed)` | managers | before the draw |
| `event_entry_contacts(event)` | managers | player phone numbers |
| `generate_draw(event)` | managers | seeded knockout with byes, or round robin |
| `assign_court(match, court, at?)` | managers | scheduling |
| `start_match(match, first_server)` | scorers | |
| `record_rally(match, 'a'|'b', expected_version?)` | scorers | BWF rally scoring; returns state + `game_over`, `match_over`, `interval`, `change_ends` |
| `undo_last_rally(match)` | scorers | replays the rally log; can reopen a just-finished match |
| `record_walkover(match, winner, reason)` | scorers | walkover / retirement |
| `match_state(match)` | public | full scoreboard JSON |
| `event_standings(event)` | public | round-robin table |
| `nearby_tournaments(lat, lng, radius_km, limit)` | public | PostGIS radius search |

Errors are raised as `CODE: message` (`FORBIDDEN`, `KYC_REQUIRED`, `INELIGIBLE`, `ALREADY_REGISTERED`,
`STALE_STATE`, …) with SQLSTATEs `42501/P0002/22023/23505/55000/40001`.

Realtime publishes `matches`, `match_games`, `entries` (RLS applies). Clients should load
`match_state()` on (re)subscribe and then apply change events.

## Scoring rules

`3x15` (BWF standard from 4 Jan 2027: to 15, win by 2, cap 21, interval at 8), `3x21`
(BWF alternate: to 21, cap 30, interval at 11), and single-game `1x21` / `1x15` for local
events. Rally winner serves; game winner serves first in the next game; change ends at the
interval of the deciding game.

## Payments (Razorpay, UPI)

1. `register_entry` → `pending_payment` with a 30-minute hold (cron releases expired holds).
2. App calls Edge Function **`create-payment-order`** `{entry_id}` with the user JWT. The amount
   is read from the database; an open order is reused on retry.
3. App opens Razorpay Checkout (UPI Intent on mobile, QR on web; UPI Collect is retired for
   merchant payments by NPCI).
4. Razorpay calls **`razorpay-webhook`**: HMAC-SHA256 signature check on the raw body, event
   stored once by `x-razorpay-event-id`, then `apply_payment_captured` confirms the entry and
   writes ledger rows. Duplicate/late/mismatched payments are handled (duplicate no-op,
   late → confirm if a slot is free else refund request, amount mismatch → `needs_review`).
5. Ledger per payment: `+fee received`, `−platform fee`, `−GST on platform fee`,
   `−organizer payable` (sums to zero).

## Deploy

```bash
supabase link --project-ref <ref>
supabase db push
supabase functions deploy create-payment-order
supabase functions deploy razorpay-webhook --no-verify-jwt
supabase secrets set PAYMENTS_MODE=live RAZORPAY_KEY_ID=rzp_... RAZORPAY_KEY_SECRET=... RAZORPAY_WEBHOOK_SECRET=...
```

Then: configure a real SMS provider (Twilio/MessageBird/Textlocal) for phone OTP, remove
`test_otp` numbers for production, and point the Razorpay dashboard webhook at
`https://<ref>.supabase.co/functions/v1/razorpay-webhook` with events `payment.captured`,
`payment.failed`, `order.paid`, `refund.processed`.

## Compliance notes (to validate with legal/tax advisors before going live)

- Funds flow only through the Payment Aggregator; organizer settlement is intended via
  Razorpay Route linked accounts, so the platform does not hold customer funds.
- Organizer payout KYC is enforced before paid registration opens; only masked identifiers
  are stored (DPDP Act 2023 data minimisation).
- GST on the platform fee is configurable (`platform_settings.platform_fee_gst_bps`, default 18%).
  If the platform collects entry fees on organizers' behalf it may be treated as an
  e-commerce operator (GST TCS, income-tax TDS under section 194-O); not yet modelled in the ledger.
- Phone OTP needs DLT-registered SMS templates in India (TRAI).

## Not built yet

Refund execution via the Razorpay Refunds API (refund requests are queued but not sent),
Route transfers/settlement reconciliation, partner consent for doubles entries, group-stage
→ knockout formats, BWF head-to-head tie-breaks, doubles service-court rotation, court
scheduling optimiser, notifications, admin console.
