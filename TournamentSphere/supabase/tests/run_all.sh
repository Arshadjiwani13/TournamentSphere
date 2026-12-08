#!/usr/bin/env bash
# Runs every backend test against the local stack:
#   1. fresh database (migrations + seed)
#   2. pgTAP suites (supabase/tests/*.sql)
#   3. end-to-end API test (auth, REST, RPC, Edge Functions, Realtime)
# Prerequisites: `supabase start` and, in another terminal,
#   supabase functions serve --env-file supabase/functions/.env
set -euo pipefail
cd "$(dirname "$0")/../.."

supabase db reset
# Realtime keeps a connection to the old database after a reset.
docker restart "$(docker ps --format '{{.Names}}' | grep realtime)" >/dev/null || true
for _ in $(seq 1 30); do
  curl -s -o /dev/null http://127.0.0.1:54321/realtime/v1/api/ping && break || sleep 1
done
sleep 3

supabase test db

eval "$(supabase status -o env | grep -E '^(ANON_KEY|SERVICE_ROLE_KEY)=' | sed 's/^/export SUPABASE_/')"
(cd supabase/tests/e2e && npm install --silent && node e2e.mjs)
