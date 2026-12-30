# TournamentSphere — how to see the demo yourself

Two ways, depending on how much time you have.

| | Option A: watch the recording | Option B: run it live on your computer |
|---|---|---|
| Time | 2 minutes | ~45 min the first time (mostly downloads), ~3 min after that |
| Needs | a browser | a Mac (or Windows with WSL2), ~8 GB free disk, 8 GB RAM |
| You see | the recorded run, bracket, 36 steps, money split | the real app updating live as points are scored, plus the database |

---

## Option A — watch the recorded demo (2 minutes)

1. Open https://claude.ai/artifact/Y4Jxm2ioogw9zNWHLu376e and sign in to claude.ai.
2. The phone recording plays at the top; scroll for the draw sheet, steps and money.

Offline copy: on GitHub open branch `claude/tender-clarke-teivv1` →
`TournamentSphere/demo/site/demo_standalone.html` → **Download raw file** → double-click it.

---

## Option B — run the live demo on your Mac

### Step 1. Install the tools (one time)

Open **Terminal** and run these one at a time.

1. Apple developer tools (gives you `git` and `python3`):
   ```bash
   xcode-select --install
   ```
2. Homebrew (skip if `brew --version` already works): follow https://brew.sh
3. Docker Desktop: download from https://www.docker.com/products/docker-desktop/ ,
   install, **open it once** and wait until it says "Engine running".
4. Supabase CLI, Node.js 22 and Flutter:
   ```bash
   brew install supabase/tap/supabase node@22
   ```
   ```bash
   brew install --cask flutter
   ```
5. Check everything is there:
   ```bash
   docker info >/dev/null && echo docker-ok; supabase --version; node --version; flutter --version
   ```
   Expect Supabase CLI 3.x or newer, Node 22.x, Flutter 3.29 or newer.
   (If `node --version` is not 22, run `brew link --overwrite node@22`.)

### Step 2. Get the code (one time)

```bash
git clone https://github.com/Arshadjiwani13/TournamentSphere.git
```
```bash
cd TournamentSphere && git checkout claude/tender-clarke-teivv1
```

### Step 3. Run the demo

```bash
./TournamentSphere/demo/run_demo.sh
```

What happens (the script prints each stage):

1. Starts the backend in Docker with fresh demo data. **The first run downloads about 2 GB**; later runs take seconds.
2. Starts the payment functions (Razorpay in mock mode — no real money).
3. Builds the app and **opens it in your browser** at http://localhost:8765.
4. In the terminal you see the story unfold: Priya creates the tournament, KYC is checked,
   four players register and pay, the draw is made. Then:
   **"Live scoring starts in 15s"** — switch to the browser tab.
5. Watch **Live now**: two semi-finals on courts 1 and 2, scores ticking point by point,
   then the final, then the section disappears when the champion is decided.

### Step 3b. Try the player path yourself (new in v0.3)

With the demo running (or after it finishes), open http://localhost:8765 and:

1. Tap **Pune Winter Open 2027** → tap **Register** on *Men's Singles Open*.
2. Sign in with mobile **99990 00003** (or 00004, 00005) and code **123456** — these are
   local test numbers; no SMS is sent. (00002 is used by the scripted demo.)
3. If asked, fill in your name, gender and date of birth → **Save and continue** (numbers already used by the scripted demo skip this step).
4. Tap **Register and pay ₹500** → in the *Test checkout* tap **Pay ₹500**
   (or **Simulate a declined payment** to see the pay-later flow).
5. You'll see **You're in**. Tap back → the ticket icon (**My entries**) shows *Confirmed · paid*.

Women can try *Women's Singles*; for *Mixed Doubles* enter a partner's test number
(e.g. 99990 00004 after that person has signed in once).

To replay the scripted version and record it: `node TournamentSphere/demo/record_player_demo.mjs`
(after `supabase db reset`).

### Step 3c. Score a match yourself (new in v0.4)

1. Prepare a fresh tournament with a draw and a scorer (stops before any point is played):
   ```bash
   cd TournamentSphere && supabase db reset && cd demo && SETUP_ONLY=1 node record_scorer_demo.mjs
   ```
2. On your phone or laptop open http://localhost:8765 → **Sign in** with **99990 00006**, code **123456**.
3. Tap the **scoreboard icon** (Matches to score) → *Arjun Mehta v Neel Joshi* → choose who serves → **Start match**.
4. Tap the top or bottom half to give that player the point. Try **Undo last point**, watch
   *Game point*, the interval at 8, and the change of ends after game 1. The ⋮ menu has
   *Walkover / Retirement*.
5. In a second browser tab (not signed in), open the home screen and tap the **Live now** card
   to watch the same match update live.

To replay the automated side-by-side recording: `node TournamentSphere/demo/record_scorer_demo.mjs`.

### Step 3d. Run a tournament as an organizer (new in v0.5)

1. Start from fresh data: `cd TournamentSphere && supabase db reset`.
2. Open http://localhost:8765 → **Host a tournament** → sign in with **99990 00001**, code **123456**
   → fill in your profile → **Become an organizer** → **Create tournament**.
3. Walk the 4 steps (name; venue, optionally paste coordinates like `18.5513, 73.9466`; add events;
   review) → **Create as draft**.
4. Free events: tap **Open registration**. Paid events: **Add payout details**, then play the
   platform admin and verify them locally:
   ```bash
   psql postgresql://postgres:postgres@127.0.0.1:54322/postgres -c "update organizer_payout_accounts set kyc_status = 'verified'"
   ```
   then go back and tap **Open registration**.
5. In another browser profile, sign in as players (99990 00002–00005) and register (step 3b).
6. Back as the organizer: **Close registration** → set seeds → **Make the draw** → tap a match to
   assign a court or **Score this match** → add a scorer by phone (99990 00006) → see **Money**.

To replay the automated recording: `node TournamentSphere/demo/record_organizer_demo.mjs` (after `supabase db reset`).

### Step 4. Look around afterwards

- **App:** refresh http://localhost:8765 — the finished tournament, nearby tournaments with distances.
- **Database:** http://127.0.0.1:54323 (Supabase Studio) → Table Editor. Useful tables:
  `tournaments`, `entries` (registrations), `matches` and `match_games` (scores),
  `rallies` (every point, who recorded it), `payments`, `ledger_entries` (the money split),
  `webhook_events` (each Razorpay notification, stored once).
- **Step log:** `TournamentSphere/demo/out/transcript.json`; **recording:** `demo/out/app_live.webm`.

### Step 5. Run it again or stop

- Run again (always starts from fresh data): repeat Step 3.
- Slower or faster scoring: `RALLY_MS=800 ./TournamentSphere/demo/run_demo.sh` (milliseconds per point).
- Stop everything and free memory:
  ```bash
  cd TournamentSphere && supabase stop
  ```
  ```bash
  pkill -f "http.server 8765"; pkill -f "supabase functions serve"
  ```

---

## Windows

Install Docker Desktop with the WSL2 backend, open an **Ubuntu (WSL)** terminal and follow Option B
with Linux installs instead of Homebrew: Supabase CLI (https://supabase.com/docs/guides/local-development/cli/getting-started),
Node 22 (https://nodejs.org), Flutter (https://docs.flutter.dev/get-started/install/linux).
Open http://localhost:8765 in your Windows browser.

## If something goes wrong

| Message | Fix |
|---|---|
| `Docker is not running` | Open Docker Desktop and wait for "Engine running". |
| `Missing: supabase` / `flutter` / `node` | Redo Step 1 item 4, then open a new Terminal window. |
| Port already in use (54321, 54322, 8765) | Another copy is running: run the Step 5 stop commands, then retry. |
| App opens but stays blank | Wait for the build to finish and refresh; check http://localhost:8765 again. |
| Scores don't move in the app | Refresh the page once during live scoring; the database's live feed may still be reconnecting. |
| Anything else | Copy the last 30 lines of the terminal and share them with me. |

## What is real in the demo

Real: the backend (database, sign-in, permissions, live updates, payment notification handling,
every rule) and the app. Stand-in: Razorpay runs in mock mode, the people and venues are fictional,
and organizer/player/scorer actions are performed by the script because those screens are not built yet.
