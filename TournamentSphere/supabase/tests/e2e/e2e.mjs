// End-to-end test of the TournamentSphere backend through its public APIs
// (Auth phone OTP, PostgREST, RPC, Edge Functions, Realtime).
// Requires: `supabase start` and `supabase functions serve --env-file supabase/functions/.env`
// with PAYMENTS_MODE=mock. Uses only local test OTP numbers from config.jsonc.
import { createClient } from "@supabase/supabase-js";
import { createHmac, randomUUID } from "node:crypto";

const URL = process.env.SUPABASE_URL ?? "http://127.0.0.1:54321";
const ANON = process.env.SUPABASE_ANON_KEY;
const SERVICE = process.env.SUPABASE_SERVICE_ROLE_KEY;
const WEBHOOK_SECRET = process.env.RAZORPAY_WEBHOOK_SECRET ?? "local-webhook-secret";
if (!ANON || !SERVICE) throw new Error("Set SUPABASE_ANON_KEY and SUPABASE_SERVICE_ROLE_KEY");

let passed = 0, failed = 0;
// Watchdog: never end without a verdict (e.g. a hung network call).
setTimeout(() => {
  console.log(`FAIL - e2e did not finish within 10 minutes (${passed} passed so far)`);
  process.exit(1);
}, 10 * 60_000).unref();
const check = (cond, name, detail) => {
  if (cond) { passed++; console.log(`ok   - ${name}`); }
  else { failed++; console.log(`FAIL - ${name}${detail ? `  :: ${JSON.stringify(detail)}` : ""}`); }
};
const opts = { auth: { persistSession: false, autoRefreshToken: false } };
const anon = createClient(URL, ANON, opts);
const admin = createClient(URL, SERVICE, opts);

async function signIn(phone) {
  const c = createClient(URL, ANON, opts);
  const { error: e1 } = await c.auth.signInWithOtp({ phone });
  if (e1) throw new Error(`otp ${phone}: ${e1.message}`);
  const { data, error } = await c.auth.verifyOtp({ phone, token: "123456", type: "sms" });
  if (error) throw new Error(`verify ${phone}: ${error.message}`);
  return { c, id: data.user.id, token: data.session.access_token };
}

async function callFn(name, token, body, headers = {}) {
  const res = await fetch(`${URL}/functions/v1/${name}`, {
    method: "POST",
    headers: { "Content-Type": "application/json", ...(token ? { Authorization: `Bearer ${token}` } : {}), ...headers },
    body: typeof body === "string" ? body : JSON.stringify(body),
  });
  return { status: res.status, body: await res.json().catch(() => null) };
}

function webhook(event, entity, eventId = `evt_${randomUUID()}`) {
  const raw = JSON.stringify({ entity: "event", event, payload: { payment: { entity } } });
  const sig = createHmac("sha256", WEBHOOK_SECRET).update(raw).digest("hex");
  return callFn("razorpay-webhook", null, raw, { "x-razorpay-signature": sig, "x-razorpay-event-id": eventId });
}

// ---------------------------------------------------------------- auth
const org = await signIn("+919999000001");
const players = [];
for (const n of [2, 3, 4, 5]) players.push(await signIn(`+91999900000${n}`));
const scorer = await signIn("+919999000006");
const adm = await signIn("+919999000009");
check(org.id && players.length === 4, "phone OTP sign-in for organizer, 4 players, scorer, admin");

const { data: prof } = await org.c.from("profiles").select("id, full_name").eq("id", org.id).single();
check(prof?.id === org.id, "profile auto-created on sign-up");

// platform admin is granted out-of-band (service role)
await admin.from("profiles").update({ roles: ["player", "admin"] }).eq("id", adm.id);

for (const [i, p] of players.entries()) {
  const { error } = await p.c.from("profiles").update({ full_name: `Player ${i + 1}`, gender: "male" }).eq("id", p.id);
  check(!error, `player ${i + 1} completes profile`, error);
}

// ---------------------------------------------------------------- organizer setup
const { data: roles } = await org.c.rpc("become_organizer");
check(roles?.includes("organizer"), "self-service organizer role");

const venueId = randomUUID();
let { error } = await org.c.from("venues").insert({
  id: venueId, name: "E2E Court Hall", city: "Pune", pincode: "411014", courts: 4,
  location: "SRID=4326;POINT(73.9400 18.5520)",
});
check(!error, "organizer creates venue", error);

const tId = randomUUID(), evId = randomUUID();
const start = new Date(Date.now() + 14 * 864e5).toISOString().slice(0, 10);
({ error } = await org.c.from("tournaments").insert({ id: tId, name: "E2E Kharadi Open", venue_id: venueId, start_date: start, end_date: start }));
check(!error, "organizer creates tournament (draft)", error);
({ error } = await org.c.from("tournament_events").insert({ id: evId, tournament_id: tId, category: "MS", name: "Men's Singles", max_entries: 8, entry_fee_paise: 50000 }));
check(!error, "organizer adds paid event (₹500, 3x15 default)", error);

const { data: draftSeen } = await anon.from("tournaments").select("id").eq("id", tId);
check(draftSeen?.length === 0, "draft hidden from public");

let r = await org.c.rpc("open_registration", { p_tournament: tId });
check(r.error?.message?.startsWith("KYC_REQUIRED"), "paid registration blocked until KYC verified", r.error);

({ error } = await org.c.from("organizer_payout_accounts").insert({ organizer_id: org.id, legal_name: "E2E Sports LLP", upi_vpa: "e2esports@okbank", pan_last4: "234F" }));
check(!error, "organizer submits payout account", error);
r = await adm.c.rpc("admin_set_kyc_status", { p_organizer: org.id, p_status: "verified" });
check(r.data?.kyc_status === "verified", "admin verifies KYC", r.error);
r = await org.c.rpc("open_registration", { p_tournament: tId });
check(r.data?.status === "registration_open", "registration opens", r.error);

// ---------------------------------------------------------------- discovery
r = await anon.rpc("nearby_tournaments", { p_lat: 18.5515, p_lng: 73.9348, p_radius_km: 10 });
const names = (r.data ?? []).map((x) => x.name);
check(names.includes("E2E Kharadi Open") && names.includes("Pune Winter Open 2027"), "near-me search finds Pune tournaments", r.error ?? names);
check(!names.includes("Mumbai Corporate Badminton League"), "near-me search excludes Mumbai (>10 km)");

r = await anon.rpc("tournament_details", { p_tournament: tId });
check(r.data?.tournament?.name === "E2E Kharadi Open" && r.data?.events?.[0]?.spots_left === 8 && r.data?.venue?.city === "Pune",
      "public tournament details: event, availability, venue", r.error ?? r.data);
r = await players[0].c.rpc("find_player_by_phone", { p_phone: "+91 99990 00003" });
check(r.data?.[0]?.full_name === "Player 2", "partner lookup by exact phone number", r.error ?? r.data);

// ---------------------------------------------------------------- registration + payment
const entries = [];
for (const [i, p] of players.entries()) {
  const { data, error: e } = await p.c.rpc("register_entry", { p_event: evId });
  check(data?.status === "pending_payment", `player ${i + 1} registers (pending payment)`, e);
  entries.push(data);
}

const unauth = await callFn("create-payment-order", null, { entry_id: entries[0].id });
check(unauth.status === 401, "payment order requires sign-in", unauth);
const wrongUser = await callFn("create-payment-order", players[1].token, { entry_id: entries[0].id });
check(wrongUser.status === 403, "cannot create an order for someone else's entry", wrongUser);

const orders = [];
for (const [i, p] of players.entries()) {
  const o = await callFn("create-payment-order", p.token, { entry_id: entries[i].id });
  check(o.status === 200 && o.body.amount_paise === 50000 && o.body.order_id.startsWith("order_"),
        `player ${i + 1} gets a Razorpay order for ₹500`, o);
  orders.push(o.body.order_id);
}
const again = await callFn("create-payment-order", players[0].token, { entry_id: entries[0].id });
check(again.body?.order_id === orders[0], "retrying Checkout reuses the open order");

const bad = await callFn("razorpay-webhook", null, JSON.stringify({ event: "payment.captured" }), { "x-razorpay-signature": "deadbeef" });
check(bad.status === 401, "webhook with a bad signature is rejected", bad);

for (const [i, orderId] of orders.entries()) {
  if (i === 3) break;                      // player 4 pays through the mock checkout below
  const evtId = `evt_e2e_${i}`;
  const entity = { id: `pay_e2e_${i}`, order_id: orderId, amount: 50000, currency: "INR", method: "upi", status: "captured" };
  const w = await webhook("payment.captured", entity, evtId);
  check(w.status === 200 && w.body.result === "confirmed", `payment.captured confirms player ${i + 1}`, w);
  if (i === 0) {
    const dup = await webhook("payment.captured", entity, evtId);
    check(dup.body?.status === "duplicate", "replayed webhook (same event id) is ignored", dup);
    const paid = await webhook("order.paid", entity);
    check(paid.body?.result === "duplicate", "order.paid after payment.captured is idempotent", paid);
  }
}
// Mock checkout (dev only): goes through the real signed-webhook path.
let mc = await callFn("mock-payment-complete", null, { order_id: orders[3] });
check(mc.status === 401, "mock checkout requires sign-in", mc);
mc = await callFn("mock-payment-complete", players[0].token, { order_id: orders[3] });
check(mc.status === 403, "mock checkout refuses someone else's order", mc);
mc = await callFn("mock-payment-complete", players[3].token, { order_id: orders[3], outcome: "failure" });
check(mc.status === 200 && mc.body.result === "noted", "declined mock payment keeps the entry payable", mc);
mc = await callFn("mock-payment-complete", players[3].token, { order_id: orders[3] });
check(mc.status === 200 && mc.body.result === "confirmed", "mock checkout confirms player 4 via the real webhook", mc);
r = await players[3].c.rpc("my_entries");
check(r.data?.[0]?.status === "confirmed" && r.data?.[0]?.payment_status === "captured" && r.data?.[0]?.tournament_name === "E2E Kharadi Open",
      "player 4's My entries shows confirmed + paid", r.error ?? r.data);

const { data: myEntry } = await players[0].c.from("entries").select("status").eq("id", entries[0].id).single();
check(myEntry?.status === "confirmed", "player sees confirmed entry");

// ---------------------------------------------------------------- draw + live scoring
r = await org.c.rpc("close_registration", { p_tournament: tId });
check(r.data?.status === "registration_closed", "registration closed", r.error);
r = await org.c.rpc("generate_draw", { p_event: evId });
check(r.data?.length === 3, "knockout draw: 4 entries -> 3 matches", r.error);
({ error } = await org.c.from("tournament_staff").insert({ tournament_id: tId, user_id: scorer.id, role: "scorer" }));
check(!error, "organizer assigns a scorer", error);
r = await scorer.c.rpc("scorer_matches");
check(r.data?.length === 3 && r.data.every((m) => m.tournament_name === "E2E Kharadi Open") && r.data.some((m) => m.round_label === "Final"),
      "scorer's match list: 3 matches with round labels", r.error ?? r.data);
r = await org.c.rpc("my_organized_tournaments");
check(r.data?.some((t) => t.name === "E2E Kharadi Open" && t.confirmed === 4), "organizer's tournament list with entry counts", r.error ?? r.data);
r = await org.c.rpc("tournament_admin", { p_tournament: tId });
check(r.data?.money?.collected === 200000 && r.data?.events?.[0]?.matches?.length === 3 && r.data?.staff?.[0]?.role === "scorer",
      "management view: money, draw and staff", r.error ?? r.data?.money);
r = await players[0].c.rpc("tournament_admin", { p_tournament: tId });
check(r.error?.code === "42501", "players cannot open the management view", r.error);
r = await players[0].c.rpc("scorer_matches");
check(r.data?.length === 0, "players have no matches to score", r.error ?? r.data);

const { data: matches } = await anon.from("matches").select("id, round, position, status").eq("event_id", evId).order("round").order("position");
check(matches?.length === 3, "public can view the draw");
const semi1 = matches.find((m) => m.round === 1 && m.position === 1);
const final = matches.find((m) => m.round === 2);

r = await players[0].c.rpc("start_match", { p_match: semi1.id, p_first_server: "a" });
check(r.error?.code === "42501", "players cannot score matches", r.error);

// Live scoreboard via Realtime (anonymous viewer).
// Realtime attaches to the database change stream lazily after SUBSCRIBED, and
// on slow machines (CI) that can take several seconds, so a fixed sleep is not
// enough. Wait for PROOF instead: subscribe (retrying on error/timeout), then
// nudge the match until the viewer receives that change. Only then score.
// (Apps do the equivalent by loading a match_state() snapshot on (re)subscribe.)
const REALTIME_READY_TIMEOUT_MS = 90_000;
const sleep = (ms) => new Promise((res) => setTimeout(res, ms));
const seen = [];
let probeSeen = false;
let channel = null;

function subscribeOnce(timeoutMs) {
  const ch = anon.channel(`live-semi-${randomUUID()}`)
    .on("postgres_changes", { event: "UPDATE", schema: "public", table: "match_games", filter: `match_id=eq.${semi1.id}` },
        (p) => seen.push(p.new))
    .on("postgres_changes", { event: "UPDATE", schema: "public", table: "matches", filter: `id=eq.${semi1.id}` },
        () => { probeSeen = true; });
  return new Promise((resolve) => {
    const timer = setTimeout(() => resolve({ ch, ok: false, why: "no SUBSCRIBED within timeout" }), timeoutMs);
    ch.subscribe((status, err) => {
      if (status === "SUBSCRIBED") { clearTimeout(timer); resolve({ ch, ok: true }); }
      else if (status === "CHANNEL_ERROR" || status === "TIMED_OUT" || status === "CLOSED") {
        clearTimeout(timer); resolve({ ch, ok: false, why: `${status}${err ? `: ${err.message}` : ""}` });
      }
    });
  });
}

async function waitForRealtime() {
  const deadline = Date.now() + REALTIME_READY_TIMEOUT_MS;
  let attempt = 0, lastWhy = "";
  while (Date.now() < deadline) {
    attempt++;
    const { ch, ok, why } = await subscribeOnce(15_000);
    if (!ok) { lastWhy = why; await anon.removeChannel(ch); await sleep(1000); continue; }
    channel = ch;
    // Probe: a harmless court change on the match; wait until the viewer sees it.
    for (let n = 0; Date.now() < deadline; n++) {
      await org.c.rpc("assign_court", { p_match: semi1.id, p_court: `probe-${n}` });
      for (let t = 0; t < 10 && !probeSeen; t++) await sleep(100);
      if (probeSeen) {
        await org.c.rpc("assign_court", { p_match: semi1.id, p_court: "1" });
        return { ready: true, attempt, ms: REALTIME_READY_TIMEOUT_MS - (deadline - Date.now()) };
      }
    }
  }
  return { ready: false, attempt, why: lastWhy || "subscribed but no change delivered" };
}

const rt = await waitForRealtime();
check(rt.ready, `realtime delivers changes to a public viewer (ready after ${rt.ms ?? "-"} ms, attempt ${rt.attempt})`, rt);

async function playMatch(id) {
  let res = await scorer.c.rpc("start_match", { p_match: id, p_first_server: "a" });
  if (res.error) return res;
  for (let i = 0; i < 30; i++) {           // 15-0, 15-0 under 3x15
    res = await scorer.c.rpc("record_rally", { p_match: id, p_winner: "a" });
    if (res.error) return res;
  }
  return res;
}
r = await playMatch(semi1.id);
check(r.data?.match_over === true && r.data?.status === "completed", "scorer plays semi-final 1 to 15-0 15-0 (3x15)", r.error);
// Every point produces exactly one match_games UPDATE (30 here); allow delivery lag.
for (let t = 0; t < 150 && seen.length < 30; t++) await sleep(100);
check(seen.length === 30, `realtime pushed every live score update to a public viewer (${seen.length}/30 events)`);
if (channel) await anon.removeChannel(channel);

const { data: card } = await anon.from("match_cards").select("side_a, side_b, games_a, status, tournament_name").eq("id", semi1.id).single();
check(card?.side_a?.startsWith("Player") && card?.games_a === 2 && card?.tournament_name === "E2E Kharadi Open",
      "public scoreboard read model shows names and score", card);

const semi2 = matches.find((m) => m.round === 1 && m.position === 2);
r = await playMatch(semi2.id);
check(r.data?.status === "completed", "semi-final 2 completed", r.error);
r = await playMatch(final.id);
check(r.data?.match_over === true, "final completed", r.error);

const { data: tFinal } = await anon.from("tournaments").select("status").eq("id", tId).single();
check(tFinal?.status === "completed", "tournament auto-completes after the final");

// ---------------------------------------------------------------- money
const { data: ledger } = await org.c.from("ledger_entries").select("account, amount_paise").eq("tournament_id", tId);
const sum = (acct) => ledger.filter((l) => !acct || l.account === acct).reduce((s, l) => s + Number(l.amount_paise), 0);
check(sum() === 0, "ledger balances to zero");
check(sum("player_payment") === 200000 && sum("organizer_payable") === -188200,
      "₹2,000 collected; ₹1,882 payable to organizer after 5% fee + 18% GST on fee", { collected: sum("player_payment"), payable: sum("organizer_payable") });

console.log(`\n${passed} passed, ${failed} failed`);
process.exit(failed ? 1 : 0);
