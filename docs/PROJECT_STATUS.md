# TournamentSphere — Project Status

## Update — v0.5 (30 Dec 2026): organizers run tournaments in the app

- **Host a tournament** (home quick action / Account): sign in → become an organizer.
- **4-step wizard:** basics (name, dates, registration deadline 11:59 pm IST, unlisted option) →
  venue (saved venues or new: city presets, courts, optional exact coordinates pasted from Google
  Maps) → events (category, age group, knockout/round robin, 3x15/3x21/1x21/1x15, capacity, fee) →
  review → saved as a **draft** (half-made drafts are removed if an event fails to save).
- **Payout details (KYC):** UPI or bank (masked), PAN last 4, GSTIN; status pending → verified by
  the platform admin (back-office step, not yet a screen). Paid registration stays blocked until verified.
- **Manage page:** next-step card (open / close / reopen registration), events with entries and
  contact numbers, **seeding**, **make / redo the draw**, matches by round with **court assignment**
  and **Score this match**, **scorers and co-organizers by phone**, **money** (received, platform
  fee, GST, due to organizer, refunds pending), **cancel** with reason (refund requests for all paid entries).

| Check | Result |
|---|---|
| pgTAP (adds `my_organized_tournaments`, `tournament_admin`, `add_staff_by_phone`, RLS fix) | ✅ **148 / 148** (18 new) |
| End-to-end API test | ✅ **61 / 61** (3 new) |
| Flutter tests (wizard incl. validation, coordinates, events; payouts; open → close → seed → draw → court → scorer → money → cancel; 360 px) | ✅ **50 / 50** (9 new) |
| Real browser: Priya runs a tournament from sign-in to draw (`demo/record_organizer_demo.mjs`) | ✅ all steps; DB: venue with 4 courts, 2 events, 4 confirmed, seed 1, draw with court 1, scorer, ledger ₹2,000 / ₹1,882 / balance 0; no page errors |

Bugs found and fixed while building:
- **RLS bug (backend):** creating a tournament and reading its id back (`INSERT … RETURNING`) was
  refused, because the read policy's helper function could not see the row being inserted. Fixed
  with a direct `organizer_id = auth.uid()` check; regression test added; drafts remain private.
- Wizard built Continue/Back controls for hidden steps too (ambiguous for screen readers and automation).
- Organizer confirmations queued behind stale snackbars; each now replaces the previous one.

Updated estimate: **backend ~85%, app ~75%, overall ~75% of MVP.** Remaining for a pilot: real
Razorpay (test keys needed), refund execution and payouts via Razorpay Route, an admin screen for
KYC review, hosted deployment, SMS provider with DLT templates, legal/tax review.

---

## Update — v0.4 (30 Dec 2026): court-side scorer screen + live scoreboard

- **Scorer:** "Matches to score" list (live → ready → waiting → finished in the last 2 h);
  pick who serves (toss) → **tap a half to give that side the point**; serve marker,
  games, **game point / match point**; announcements for **interval**, **game over and change of
  ends** (the board flips to match the court); **Undo last point** (also reopens a just-finished
  match); **walkover / retirement** with reason; swap ends manually.
- **Two scorers on one match:** each tap carries the version the scorer saw; a conflicting tap is
  rejected by the server, the screen reloads the real score and tells the scorer.
- **Instant taps:** points and serve update on tap; taps are saved in order; a game-ending tap is
  left to the server, which decides game and match ends.
- **Spectators:** tapping a *Live now* card opens a read-only scoreboard that updates live.

| Check | Result |
|---|---|
| pgTAP (adds `scorer_matches`, round labels, richer `match_state`) | ✅ **130 / 130** (12 new) |
| End-to-end API test | ✅ **58 / 58** (2 new) |
| Flutter tests (BWF rules 3x15/3x21 incl. deuce and caps, game/match point, change of ends, second-scorer conflict, undo across games, retirement, read-only live view, 360 px layout) | ✅ **41 / 41** (17 new) |
| Real browsers, scorer + spectator side by side (`demo/record_scorer_demo.mjs`) | ✅ full match 15–12, 15–7; 49 rallies in DB (undone mis-tap excluded); winner advanced to final; no page errors |

Found by the side-by-side recording and fixed: while a tap was still being saved, the scorer's
serve marker briefly lagged the points. The board now applies in-flight taps to points *and* serve
(tested). Also confirmed in the real app: the SMS rate limit shows "Please wait a few seconds".

Updated estimate: **backend ~80%, app ~60%, overall ~65% of MVP.** Remaining for a pilot:
organizer wizard (create tournament, events, draw, courts, scorers in the app), real Razorpay,
hosted deployment, legal/tax review. Nice-to-have for scorers: keep-screen-awake, offline queue.

---

## Update — v0.3 (30 Dec 2026): player path in the app

A player can now go from discovery to a confirmed, paid entry in the app:
**home → tournament details → Register → phone-OTP sign-in → profile (name, gender, date of
birth) → registration (singles, or doubles with partner found by exact phone number) → test
checkout → "You're in" → My entries (pay later, withdraw with refund request).**

| Check | Result |
|---|---|
| pgTAP (adds `tournament_details`, `find_player_by_phone`, `my_entries`) | ✅ **118 / 118** (18 new) |
| End-to-end API test (adds details, partner lookup, mock checkout success/decline/refusals, My entries) | ✅ **56 / 56** (6 new) |
| Flutter tests (adds sign-in incl. wrong code, profile, details, paid register + pay, ineligible message, mixed-doubles partner lookup, decline → pay later → withdraw, 360 px layout) | ✅ **24 / 24** (13 new) |
| Real browser run of the whole journey against the local backend (`demo/record_player_demo.mjs`) | ✅ all API calls 200, no page errors; DB verified: entry confirmed, ₹500 captured via webhook, ledger sums to 0 |

Payments: the app uses a payment-gateway interface. Until Razorpay test keys are configured it
opens a clearly labelled **test checkout** ("No real money moves"); the server-side
`mock-payment-complete` function (refused unless `PAYMENTS_MODE=mock`) sends the same signed
webhook Razorpay would, so the real confirmation path runs. **Next for payments:** Razorpay
Checkout (UPI Intent on Android, QR/checkout.js on web) behind the same interface — needs test keys.

Found and fixed during this work: checkout header overflowed on narrow screens / large text
(now wraps); browser recordings now use IST so deadlines read correctly.

Updated estimate: **backend ~75%, app ~45%, overall ~55% of MVP.** Still missing for a pilot:
real Razorpay, scorer screen, organizer wizard, hosted deployment, legal/tax review.

---

## Status check — 30 Dec 2026

**Condition: working alpha.** Backend is MVP-grade and fully tested; the app has one screen
(home with live scores); nothing is deployed (no hosted Supabase project yet); payments have
only run in mock mode; no real users have tried it. No code changes between 8 and 30 Dec.

**Correction — CI was flaky, not green.** The 8 Dec report said "CI green" based on the first
run only. The backend job then failed on 3 of 5 runs (`9047705`, `681a3ab`, `426d0b6`), every
time on one end-to-end check: *realtime pushed live score updates to a public viewer (0 events)*.
All 100 pgTAP checks and the other 48 end-to-end checks passed in those runs.

- **Cause:** the test waited a fixed 2 s after subscribing. Realtime attaches to the database
  change stream lazily; measured readiness is 1.1–3.5 s with Realtime limited to 1 CPU, so on
  slower CI runners the first points were missed. A product defect was ruled out: live updates
  worked in every local run and in the recorded demo.
- **Reproduced locally:** with Realtime limited to 1 CPU, the old test failed 1 of 3 runs (0 events).
- **Fix:** the test now subscribes with a timeout and retries, then *proves* delivery (nudges the
  match until the viewer receives the change) before scoring, requires all 30 score events, and
  has a 10-minute watchdog so it can never end without a verdict.
- **Verified:** new test passed 8 of 8 runs under the 1-CPU limit (ready in 1.1–3.5 s, 30/30
  events each time), plus a full suite run: pgTAP 100/100, end-to-end 50/50. On GitHub, commit
  `80069b4` passed both jobs; its log shows Realtime ready after 2,388 ms, which confirms why the
  old fixed 2 s wait failed there intermittently.

## Update — v0.2 (8 Dec 2026): Supabase backend + working app

Decisions taken: **Supabase** backend · **badminton** first · **all user types** (players,
organizers, co-organizers, scorers, platform admin) · **UPI payments at MVP** (Razorpay).

### Evaluation results (all run locally on the full Supabase stack)

| Suite | Result |
|---|---|
| Migrations (9) + seed on PostgreSQL 17 / PostGIS | ✅ apply cleanly |
| pgTAP — security/RLS (16), registration (25), draws (14), scoring (28), payments (17) | ✅ **100 / 100** |
| End-to-end through public APIs (phone OTP → KYC → registration → Razorpay order → signed webhooks → draw → live scoring with Realtime → ledger) | ✅ **50 / 50** (30 Dec: Realtime readiness check added) |
| Flutter `analyze` | ✅ 0 issues (was 12 errors) |
| Flutter tests (models, formatting, cubit incl. live updates, widgets incl. 360 px phone overflow check) | ✅ **14 / 14** (was 0 runnable) |
| Flutter web build | ✅ (was failing) |
| App in Chromium against the live local backend | ✅ 3 API calls, 0 console errors (`eval-screenshots/app_v0.2_mobile.png`) |

Bugs caught by these evals and fixed: Postgres regex repetition limit (UPI VPA check), missing
`id` insert grants (blocks client-generated IDs), live-card overflow on phones, Upcoming list
sorted newest-first (supabase-dart `order()` defaults to descending), "Closed" shown for live tournaments.

### Status matrix (v0.2)

| Module | Status | Notes |
|---|---|---|
| Normalized schema (profiles, venues, tournaments, events, entries, matches, games, rallies) | ✅ | `supabase/migrations` |
| Sport-plugin model (badminton 3x15 / 3x21 / 1x21 / 1x15, categories MS…OD) | ✅ | BWF 3x15 standard from 4 Jan 2027 |
| Auth: phone OTP, auto profile, roles, self-service organizer, admin | ✅ | real SMS provider + DLT templates needed for production |
| RLS + column-level privacy (phone/DOB hidden) | ✅ | tested |
| Tournament lifecycle, KYC gate for paid events, cancellation → refund requests | ✅ | |
| Registration: eligibility (gender, mixed, age), duplicates, capacity, waitlist, 30-min payment holds, cron expiry | ✅ | |
| Draws: seeded knockout with byes, round robin, standings | ✅ | group stage → KO, BWF head-to-head tie-breaks pending |
| Live scoring: rally scoring, interval/change ends, optimistic concurrency, undo via replay, walkover/retirement, auto-advance, auto-complete | ✅ | doubles service-court rotation pending |
| Realtime scoreboards | ✅ | |
| Geo discovery (PostGIS) | ✅ | device location not yet wired in app (defaults to Pune) |
| Payments: Razorpay orders, signed idempotent webhooks, late/duplicate/mismatch handling, double-entry ledger | ✅ | mock mode tested; live keys not yet used |
| Refund execution (Razorpay Refunds API), Route settlements, reconciliation | ⬜ | requests are queued in `refunds` |
| Flutter: Supabase wiring, home (live now / near you / upcoming), clean state management | ✅ | |
| Flutter: sign-in, tournament details, registration + Checkout, organizer wizard, scorer screen, brackets | ⬜ | next |
| Notifications, admin console | ⬜ | |
| CI (GitHub Actions: backend + Flutter) | ✅ | was flaky (backend failed 3 of 5 runs on a Realtime timing check); fixed 30 Dec — green on GitHub (Realtime ready in 2.4 s there, longer than the old 2 s wait) |

**Estimated completion: backend ~70% of MVP; app ~20% of MVP; overall ~45%.**

### Next steps (in order)
1. App: phone-OTP sign-in → profile completion → tournament details → register → Razorpay Checkout.
2. App: scorer screen (big two-button UI on `record_rally`, undo, Realtime) and bracket view.
3. App: organizer wizard (venue, events, fees, open/close registration, draw, courts).
4. Backend: refund execution + Razorpay Route transfers; reconciliation job.
5. Production: Supabase project, SMS provider with DLT, Razorpay live keys, legal/tax review.

---

# Original assessment (baseline commit `b2f615e`)

_Assessment date: 8 Dec 2026. Baseline commit: `b2f615e` ("Add files via upload"), the only commit in the repository._

---

## 1. What TournamentSphere is meant to be (reconstructed intent)

Inferred from the schema, the dependency list and the UI copy:

**A multi-sport tournament discovery and management platform, aimed first at India**, where:

| Capability | Evidence in code |
|---|---|
| Players discover tournaments **near them** | `geolocator` dependency, `location JSONB` on users and tournaments, a geo index (GIST), "Tournaments Near You" section |
| Organizers **create and run** tournaments | `organizer_id`, `status DEFAULT 'DRAFT'`, `visibility`, `format` (KNOCKOUT, ROUND_ROBIN), "Create Tournament" button ("Tournament Creation Wizard") |
| **Any sport** can be added via a **plugin model** | `sport_plugins` table: `rules` (scoring system, match duration, tiebreakers), `ui_components` (which scoring view / bracket renderer / stats display to load), `validations` (e.g. team size 5–11) |
| **Live scores** and brackets | "Live Tournament Scores" section; `matches JSONB`; `bracketRenderer`, `scoringInterface` keys in the plugin |
| **Registration**, sponsors, prizes | "Register Now" button, `participants JSONB`, `sponsors JSONB`, prize display |
| **Phone-number identity** (OTP-style login) | `users.phone_number UNIQUE NOT NULL`, email optional |
| Role-based users (player / organizer / admin) | `users.roles TEXT[]` |
| Cross-platform client (web + mobile) | Flutter, BLoC state management, `dio` (REST) and `graphql_flutter` (GraphQL) both declared |

The core differentiator is the **sport-plugin architecture**: sport-specific rules and UI are data, so adding badminton or kabaddi should not require new tables or core code.

---

## 2. Repository inventory

```
TournamentSphere/
├── database/schemas/
│   ├── sport_plugin.sql   39 lines  table + cricket seed
│   ├── user.sql           33 lines  table, 3 indexes, updated_at trigger
│   └── tournament.sql     41 lines  table, geo + status index, trigger
└── frontend/              Flutter app (web target only)
    ├── lib/main.dart                                   78 lines
    ├── lib/features/home/cubit/home_cubit.dart         65 lines
    ├── lib/features/home/presentation/pages/home_page.dart
    ├── lib/features/home/presentation/widgets/ (4 widgets, ~530 lines)
    ├── test/ (2 tests)
    ├── web/ (index.html, manifest, icons)
    ├── create_placeholders.py   (generates dummy tournament images)
    └── pubspec.yaml / pubspec.lock
```

~1,140 lines in total. **No backend/API layer exists.** No `android/`, `ios/`, `assets/`, `.gitignore`, or `home_state.dart` were uploaded.

---

## 3. Evaluations run

All evals ran on copies of the code; the repository itself was not modified (other than adding this report).

| # | Eval | Tool | Result |
|---|---|---|---|
| E1 | Apply SQL schemas (file order and dependency order) | PostgreSQL 16.15 | ❌ **2 hard errors** in both orders |
| E2 | Patched SQL: create, insert user, insert tournament, nearest-tournament query, FK check | PostgreSQL 16.15 | ✅ Works after 2 fixes |
| E3 | Resolve dependencies against `pubspec.lock` | Flutter 3.27.4 / 3.29.3 | ❌ on 3.27 (lock needs Dart ≥ 3.7) · ✅ on **3.29.3**, the SDK the project was built with |
| E4 | Static analysis (`flutter analyze`) | Flutter 3.29.3 | ❌ **12 errors**, 10 warnings, 16 infos |
| E5 | Unit/widget tests (`flutter test`), as committed | Flutter 3.29.3 | ❌ Cannot start: missing asset folders and fonts |
| E6 | Web build (`flutter build web`), as committed | Flutter 3.29.3 | ❌ Compile error in `main.dart:46` |
| E7 | Tests and build after 3 minimal patches | Flutter 3.29.3 | ✅ Build passes · ❌ test fails: layout crash (34 `hasSize` assertions, infinite width) |
| E8 | After also fixing the layout bug | Flutter 3.29.3 | ✅ Build passes · ⚠️ test reports 8 RenderFlex overflow warnings (cosmetic) |
| E9 | Render the built app in Chromium (412 px mobile, 1280 px desktop) | Playwright | ✅ Home page renders, 0 console errors |
| E10 | `create_placeholders.py` | Python 3 + Pillow 13 | ❌ `draw.textsize` was removed in Pillow 10; also hard-coded macOS path |
| E11 | Are declared dependencies used? | grep | 11 of 13 packages are **never imported** |

### 3.1 Defects found (with evidence)

#### Database
1. **`sport_plugin.sql:38` breaks the cricket seed.** `"enum:['dry', 'green', 'dusty']"` contains single quotes inside a single-quoted SQL literal → `syntax error at or near "dry"`. Result: `sport_plugins` has **0 rows**.
2. **`tournament.sql:23` geo index cannot be created.** `(location->'coordinates')::point` fails twice: the expression needs an extra pair of parentheses, and even then PostgreSQL reports `cannot cast type jsonb to point`. The fix is either `point((location->'coordinates'->>0)::float8, (location->'coordinates'->>1)::float8)` or, better, **PostGIS** `geography(Point,4326)`.
3. **Load order not defined.** `tournament.sql` references `users` and `sport_plugins`. File (alphabetical) order still works by chance, but no migration tool or ordering exists.
4. **No integrity constraints.** E2 confirmed that the DB accepts `end_date < start_date`, `format = 'NONSENSE'`, and any `status`. There are no CHECK constraints or enums.
5. **Data model mismatch.** The UI shows Football, Basketball and Tennis. The DB seeds only Cricket, so creating a football tournament violates the `tournaments_sport_id_fkey` foreign key (E2).
6. **Structural:** `participants`, `matches`, `sponsors` are JSONB blobs inside `tournaments`. This is acceptable for a prototype but blocks live scoring (concurrent writes to one row), per-match queries, player stats and leaderboards.

#### Frontend (12 compile errors)
7. **`main.dart:46`**: `return ErrorWidget.builder = (...) {...}` returns a function where a `Widget` is required. **This alone stops the app from compiling.**
8. **`home_cubit.dart`**: `part 'home_state.dart'` points to a file that does not exist, and the `Tournament` model is never defined. That accounts for 10 errors. The cubit also builds `Tournament` in two incompatible shapes (`location/date` vs `organizer/startDate/participantsCount`), and it is **not wired into the UI**.
9. **`test/widget_test.dart`** still uses the Flutter template `MyApp` counter test.
10. **`test/home_page_test.dart`** is `skip: true` and expects headers ("Quick Sports Actions") that no longer match the UI ("🚨 QUICK SPORTS ACTIONS 🚨").
11. **`pubspec.yaml`** declares `assets/`, `assets/icons/`, `assets/images/`, `assets/fonts/` and three Roboto font files, **none of which are in the repo**. Every build and test aborts before compiling.
12. **Layout crash (root cause of the skipped test):** `home_page.dart` wraps `LiveScoresSection` in a horizontal `SingleChildScrollView`. Inside it, a `LayoutBuilder` computes card width from `constraints.maxWidth`, which is **Infinity**, so the cards get infinite width and 34 `hasSize` assertions fire. Removing the outer scroll view fixes it (E8).
13. **Debug scaffolding left in:** red banner headers with 🚨 emojis, "TournamentSphere Debug" title, `print` logging on every build, and a global `debugPrint` override.
14. **Hard-coded content:** all cards use static text with 2024 dates and USD prizes ($50,000), which conflicts with the India focus (Mumbai/Bangalore in the cubit).
15. **UX:** "View Details" button text renders purple-on-blue (low contrast; `foregroundColor` not set), and the Tennis live card is clipped on mobile.
16. **Web bootstrap:** `web/index.html` loads `main.dart.js` directly instead of Flutter's standard `flutter_bootstrap.js`. It works today (E9) but bypasses service worker, renderer selection and loading-progress handling.
17. **No navigation:** there is 1 screen, no routes, and every button only shows a "coming soon" SnackBar.

#### Tooling
18. `create_placeholders.py` uses a Pillow API that was removed in Pillow 10 and writes to `/Users/arshadjiwani/CascadeProjects/...`, so it fails on any other machine.
19. Unused dependencies: `provider`, `bloc` (direct), `dio`, `graphql_flutter`, `geolocator`, `adaptive_theme`, `flutter_svg`, `material_design_icons_flutter`, `json_annotation`, `intl`, `flutter_localizations`. `provider` and `flutter_bloc` overlap; `dio` and `graphql_flutter` signal that the REST-vs-GraphQL decision was never made.

---

## 4. Status matrix

Legend: ✅ Done · 🟡 Partially built / broken · ⬜ Not started

| Module | Status | Notes |
|---|---|---|
| Product concept & data model direction | 🟡 | Sound plugin idea; 3 tables only |
| `users` table | ✅ | Works; missing auth/OTP tables |
| `sport_plugins` table | 🟡 | Table OK; seed broken (defect 1); only cricket |
| `tournaments` table | 🟡 | Created; geo index broken (2); no constraints (4) |
| Teams / players / registrations / matches / score events tables | ⬜ | Hidden inside JSONB |
| DB migrations tooling | ⬜ | |
| **Backend API (REST/GraphQL)** | ⬜ | **Does not exist** |
| Auth (phone OTP), roles/permissions | ⬜ | |
| Flutter project scaffold | 🟡 | Web only; missing assets/android/ios |
| App shell / theme | 🟡 | Compile error (7); debug theme |
| Home page UI (4 sections) | 🟡 | Renders after fixes; static data; debug styling |
| State management (HomeCubit) | 🟡 | Started, does not compile, not wired |
| Domain models (`Tournament`, etc.) | ⬜ | Referenced but never written |
| Data/repository layer (API client) | ⬜ | `dio`/`graphql` unused |
| Navigation / routing | ⬜ | |
| Tournament details page | ⬜ | |
| Create-tournament wizard | ⬜ | |
| Registration flow & entry-fee payment | ⬜ | |
| Fixture/bracket generation (knockout, round-robin) | ⬜ | |
| Live scoring (scorer app + real-time feed) | ⬜ | |
| Geo "near me" discovery | ⬜ | Only schema intent |
| Sport-plugin runtime (rules engine, dynamic UI) | ⬜ | Only schema intent |
| Notifications | ⬜ | |
| Tests | 🟡 | 2 tests, both invalid |
| CI/CD, deployment | ⬜ | |

**Overall completion estimate: ~5–8% of an MVP.** What exists is a data-model sketch plus a clickable home-page mock-up. All the business logic (brackets, scoring, registration, payments, auth, API) is still to be built.

---

## 5. Recommended path to completion

### Phase 0 — Make it green (≈ 0.5 day)
- Fix SQL defects 1–2; add CHECK constraints; add a migration tool (e.g. Flyway, or the backend framework's migrator).
- Fix `main.dart:46`; add `assets/` (or remove the declarations); remove the debug banners and prints.
- Fix the LiveScores layout; rewrite both tests; add a `.gitignore`; regenerate `android/` and `ios/` with `flutter create .`.
- Remove unused dependencies; **decide REST vs GraphQL** and choose either `provider` or `flutter_bloc`.
- Add CI (GitHub Actions: `flutter analyze`, `flutter test`, SQL apply against a Postgres service).

### Phase 1 — Core domain & backend (≈ 2–3 weeks part-time)
- Normalized schema: `teams`, `team_members`, `registrations`, `matches`, `match_events` (ball-by-ball / point-by-point), `venues` (PostGIS).
- Backend options to decide: **Supabase** (Postgres + auth with phone OTP + realtime + storage; fastest for a solo builder), NestJS, or Go.
- Phone-OTP auth; roles (player, organizer, scorer, admin).
- Tournament CRUD + lifecycle (`DRAFT → REGISTRATION_OPEN → SCHEDULED → LIVE → COMPLETED / CANCELLED`).

### Phase 2 — MVP for one sport (≈ 3–4 weeks)
- Choose **one** sport end-to-end (cricket is seeded; badminton is simpler to score and fits your own playing background).
- Create-tournament wizard → registration → automatic fixtures (knockout with byes and seeding; round-robin with Berger tables) → scorer screen → live scoreboard → results and standings.
- Geo discovery (radius search with PostGIS `ST_DWithin`).

### Phase 3 — Platform features
- Sport-plugin runtime: rules engine reading `sport_plugins.rules`; plugin-driven UI registry keyed by `ui_components`.
- Entry fees and prize payouts (UPI collect / payment gateway; organizer settlement and refunds). This overlaps directly with payments/compliance expertise: KYC for organizers receiving funds, refund SLAs, and GST invoices.
- Notifications (push/SMS/WhatsApp), sponsors, player stats and leaderboards, admin console.

---

## 6. Decisions needed before building further

1. **Backend stack:** Supabase (managed) vs custom API (NestJS / Spring / Go)?
2. **MVP sport:** cricket, badminton, or both?
3. **Primary user:** local amateur organizers (academies, corporate leagues, societies) vs players discovering events?
4. **Monetization at MVP:** free, organizer subscription, or a commission on entry fees (requires the payments module early)?
5. **Platforms:** Android-first + web, or web-only PWA first?

---

## Appendix A — Reproduction commands

```bash
# Database (PostgreSQL 16)
psql -d ts -f database/schemas/sport_plugin.sql   # → syntax error at or near "dry"
psql -d ts -f database/schemas/user.sql           # → OK
psql -d ts -f database/schemas/tournament.sql     # → syntax error at or near "::"

# Frontend (Flutter 3.29.3 / Dart 3.7.2 — matches pubspec.lock)
cd frontend
flutter pub get --enforce-lockfile   # OK
flutter analyze                      # 12 errors
flutter test                         # fails: missing assets/
flutter build web                    # fails: lib/main.dart:46
```
