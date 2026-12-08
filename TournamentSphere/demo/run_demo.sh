#!/usr/bin/env bash
# One-command live demo of TournamentSphere on your own computer.
#   1. starts the local Supabase backend (Docker) with fresh demo data
#   2. serves the payment Edge Functions (Razorpay in mock mode)
#   3. builds and serves the Flutter web app on http://localhost:8765
#   4. opens the app in your browser
#   5. plays a full tournament through the real APIs; watch the scores update
#
# Prerequisites: Docker Desktop (running), Supabase CLI, Flutter, Node 22, python3.
# Re-run any time: every run starts from fresh data.
# Options:  RALLY_MS=450 (pause between points)  WATCH_DELAY_MS=15000 (time to look before play)
set -euo pipefail
cd "$(dirname "$0")/.."            # -> TournamentSphere/
ROOT=$(pwd)
APP_URL=http://localhost:8765
say() { printf '\n\033[1;32m==> %s\033[0m\n' "$*"; }

for cmd in docker supabase flutter node npm python3; do
  command -v "$cmd" >/dev/null || { echo "Missing: $cmd (see docs/DEMO_GUIDE.md)"; exit 1; }
done
docker info >/dev/null 2>&1 || { echo "Docker is not running. Start Docker Desktop and try again."; exit 1; }

say "1/6 Local settings (dummy values, safe for a demo)"
[ -f supabase/.env ] || cp supabase/.env.example supabase/.env
[ -f supabase/functions/.env ] || cp supabase/functions/.env.example supabase/functions/.env

say "2/6 Starting the Supabase backend (first run downloads ~2 GB of images)"
supabase status >/dev/null 2>&1 || supabase start
supabase db reset
docker restart "$(docker ps --format '{{.Names}}' | grep realtime | head -1)" >/dev/null

say "3/6 Starting payment functions (Razorpay mock mode)"
pkill -f "supabase functions serve" 2>/dev/null || true
nohup supabase functions serve --env-file supabase/functions/.env > /tmp/tournamentsphere-functions.log 2>&1 &
for _ in $(seq 1 60); do grep -q "Serving functions" /tmp/tournamentsphere-functions.log 2>/dev/null && break; sleep 2; done

say "4/6 Building the app"
(cd frontend && flutter pub get >/dev/null && flutter build web)
pkill -f "http.server 8765" 2>/dev/null || true
nohup python3 -m http.server 8765 -d "$ROOT/frontend/build/web" > /tmp/tournamentsphere-web.log 2>&1 &

say "5/6 Preparing the demo script"
eval "$(supabase status -o env | grep -E '^(ANON_KEY|SERVICE_ROLE_KEY)=' | sed 's/^/export SUPABASE_/')"
(cd demo && npm install --silent)
[ -n "${PW_CHROMIUM:-}" ] || (cd demo && npx playwright install chromium >/dev/null)

say "6/6 Opening the app: $APP_URL"
sleep 2
if command -v open >/dev/null; then open "$APP_URL"
elif command -v xdg-open >/dev/null; then xdg-open "$APP_URL" >/dev/null 2>&1 || true
elif command -v cmd.exe >/dev/null; then cmd.exe /c start "$APP_URL" >/dev/null 2>&1 || true
else echo "Open $APP_URL in your browser"; fi

(cd demo && RALLY_MS="${RALLY_MS:-450}" WATCH_DELAY_MS="${WATCH_DELAY_MS:-15000}" node record_demo.mjs)

say "Done"
cat <<EOF
  App:                 $APP_URL   (refresh to see the finished tournament)
  Database browser:    http://127.0.0.1:54323   (Supabase Studio: tables, payments, ledger)
  Recording + log:     demo/out/app_live.webm, demo/out/transcript.json
  Stop everything:     supabase stop && pkill -f "http.server 8765"; pkill -f "supabase functions serve"
EOF
