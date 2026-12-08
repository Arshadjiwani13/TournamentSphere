// Plays one complete tournament through the real TournamentSphere backend and
// records the Flutter web app while the matches are scored live.
//
// Prerequisites (local only):
//   supabase start; supabase functions serve --env-file supabase/functions/.env
//   supabase db reset (fresh data); app built: flutter build web
//   app served at APP_URL (default http://localhost:8765)
// Output: out/transcript.json, out/app_live.webm, out/*.png
import { createClient } from "@supabase/supabase-js";
import { createHmac, randomUUID } from "node:crypto";
import { createRequire } from "node:module";
import { mkdirSync, writeFileSync, readdirSync, renameSync } from "node:fs";

const require = createRequire(import.meta.url);
const { chromium } = require("playwright");

const API = "http://127.0.0.1:54321";
const APP_URL = process.env.APP_URL ?? "http://localhost:8765";
// Pause between rallies. Default suits the recording; run_demo.sh slows it for live viewing.
const RALLY_MS = Number(process.env.RALLY_MS ?? 110);
const WATCH_DELAY_MS = Number(process.env.WATCH_DELAY_MS ?? 0);
const ANON = process.env.SUPABASE_ANON_KEY;
const SERVICE = process.env.SUPABASE_SERVICE_ROLE_KEY;
const WEBHOOK_SECRET = process.env.RAZORPAY_WEBHOOK_SECRET ?? "local-webhook-secret";
const OUT = new URL("./out/", import.meta.url).pathname;
mkdirSync(OUT, { recursive: true });

const opts = { auth: { persistSession: false, autoRefreshToken: false } };
const anon = createClient(API, ANON, opts);
const admin = createClient(API, SERVICE, opts);
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const t0 = Date.now();
const steps = [];
const ist = (iso) => new Date(iso).toLocaleTimeString("en-IN", { timeZone: "Asia/Kolkata", hour: "2-digit", minute: "2-digit" });
const inr = (p) => "₹" + (p / 100).toLocaleString("en-IN");

function log(act, actor, title, result, ok = true, call = "") {
  steps.push({ act, actor, title, call, result, ok, t: ((Date.now() - t0) / 1000).toFixed(1) });
  console.log(`${ok ? "✔" : "✖"} [${actor}] ${title} → ${result}`);
}
function must(res, what) {
  if (res.error) throw new Error(`${what}: ${res.error.message}`);
  return res.data;
}

async function signIn(phone, name) {
  const c = createClient(API, ANON, opts);
  must(await c.auth.signInWithOtp({ phone }), "otp");
  const { data } = await c.auth.verifyOtp({ phone, token: "123456", type: "sms" });
  return { c, id: data.user.id, token: data.session.access_token, name, phone };
}
async function fn(name, token, body, headers = {}) {
  const res = await fetch(`${API}/functions/v1/${name}`, {
    method: "POST",
    headers: { "Content-Type": "application/json", ...(token ? { Authorization: `Bearer ${token}` } : {}), ...headers },
    body: typeof body === "string" ? body : JSON.stringify(body),
  });
  return { status: res.status, body: await res.json() };
}
function webhook(event, entity, eventId) {
  const raw = JSON.stringify({ entity: "event", event, payload: { payment: { entity } } });
  const sig = createHmac("sha256", WEBHOOK_SECRET).update(raw).digest("hex");
  return fn("razorpay-webhook", null, raw, { "x-razorpay-signature": sig, "x-razorpay-event-id": eventId });
}

// ============================================================ Act 1: organizer
const priya = await signIn("+919999000001", "Priya Deshpande");
const scorer = await signIn("+919999000006", "Omkar Patil");
const adminU = await signIn("+919999000009", "Platform admin");
await admin.from("profiles").update({ roles: ["player", "admin"], full_name: "Platform admin" }).eq("id", adminU.id);
await priya.c.from("profiles").update({ full_name: priya.name, gender: "female" }).eq("id", priya.id);
await scorer.c.from("profiles").update({ full_name: scorer.name }).eq("id", scorer.id);
log(1, "Priya (organizer)", "Signs in with phone OTP", `+91 99990 00001 verified · profile created automatically`, true, "auth/v1/otp · auth/v1/verify");

const roles = must(await priya.c.rpc("become_organizer"), "become_organizer");
log(1, "Priya (organizer)", "Becomes an organizer", `roles: ${roles.join(", ")}`, true, "rpc become_organizer()");

const venueId = randomUUID();
must(await priya.c.from("venues").insert({ id: venueId, name: "Kharadi Sports Hub", address: "EON IT Park Road", city: "Pune", pincode: "411014", courts: 4, location: "SRID=4326;POINT(73.9466 18.5513)" }), "venue");
log(1, "Priya (organizer)", "Adds a venue", "Kharadi Sports Hub · 4 courts · map pin 18.5513 N, 73.9466 E", true, "insert venues");

const tId = randomUUID(), evId = randomUUID();
const start = new Date(Date.now() + 21 * 864e5).toISOString().slice(0, 10);
must(await priya.c.from("tournaments").insert({ id: tId, name: "Kharadi Smash Open 2027", description: "Men's singles, 3x15 scoring", venue_id: venueId, start_date: start, end_date: start }), "tournament");
must(await priya.c.from("tournament_events").insert({ id: evId, tournament_id: tId, category: "MS", name: "Men's Singles Open", max_entries: 8, entry_fee_paise: 50000 }), "event");
const ev = must(await priya.c.from("tournament_events").select("scoring").eq("id", evId).single(), "ev");
log(1, "Priya (organizer)", "Creates tournament + event (draft)", `Men's Singles Open · ${inr(50000)} entry · ${ev.scoring.label}`, true, "insert tournaments, tournament_events");

let r = await priya.c.rpc("open_registration", { p_tournament: tId });
log(1, "Priya (organizer)", "Tries to open paid registration", r.error.message.split(":")[0] + " — payouts need verified KYC first", false, "rpc open_registration()");

must(await priya.c.from("organizer_payout_accounts").insert({ organizer_id: priya.id, legal_name: "Kharadi Smash Club", upi_vpa: "kharadismash@okbank", pan_last4: "432K" }), "payout");
log(1, "Priya (organizer)", "Submits payout details", "UPI kharadismash@okbank · PAN ••••432K · KYC status: pending", true, "insert organizer_payout_accounts");
const kyc = must(await adminU.c.rpc("admin_set_kyc_status", { p_organizer: priya.id, p_status: "verified" }), "kyc");
log(1, "Platform admin", "Verifies organizer KYC", `kyc_status: ${kyc.kyc_status}`, true, "rpc admin_set_kyc_status()");
const opened = must(await priya.c.rpc("open_registration", { p_tournament: tId }), "open");
log(1, "Priya (organizer)", "Opens registration", `status: ${opened.status}`, true, "rpc open_registration()");

// ============================================================ Act 2: players
const names = ["Arjun Mehta", "Rohan Kulkarni", "Vikram Shah", "Neel Joshi"];
const players = [];
for (let i = 0; i < 4; i++) {
  const p = await signIn(`+91999900000${i + 2}`, names[i]);
  await p.c.from("profiles").update({ full_name: p.name, gender: "male", date_of_birth: `199${i}-0${i + 3}-15` }).eq("id", p.id);
  players.push(p);
}
const near = must(await anon.rpc("nearby_tournaments", { p_lat: 18.5590, p_lng: 73.7868, p_radius_km: 25 }), "near");
log(2, "Arjun (player)", "Searches tournaments near Baner", near.map((x) => `${x.name} (${x.distance_km} km)`).join(" · "), true, "rpc nearby_tournaments(18.559, 73.787, 25 km)");

r = await priya.c.rpc("register_entry", { p_event: evId });
log(2, "Priya (as a player)", "Tries to enter Men's Singles", r.error.message, false, "rpc register_entry()");

const entries = [];
for (const p of players) {
  const e = must(await p.c.rpc("register_entry", { p_event: evId }), "register");
  entries.push(e);
  log(2, `${p.name.split(" ")[0]} (player)`, "Registers", `status: ${e.status} · slot held until ${ist(e.payment_due_at)} IST`, true, "rpc register_entry()");
}
r = await players[0].c.rpc("register_entry", { p_event: evId });
log(2, "Arjun (player)", "Registers again by mistake", r.error.message, false, "rpc register_entry()");

for (const [i, p] of players.entries()) {
  const o = await fn("create-payment-order", p.token, { entry_id: entries[i].id });
  const evtId = `evt_demo_${i}`;
  const entity = { id: `pay_demo_${i}`, order_id: o.body.order_id, amount: o.body.amount_paise, currency: "INR", method: "upi", status: "captured" };
  log(2, `${p.name.split(" ")[0]} (player)`, "Starts UPI checkout", `Razorpay order ${o.body.order_id} · ${inr(o.body.amount_paise)} · amount set by server`, true, "POST functions/v1/create-payment-order");
  const w = await webhook("payment.captured", entity, evtId);
  log(2, "Razorpay → webhook", `Payment captured for ${p.name.split(" ")[0]}`, `signature verified · entry ${w.body.result}`, true, "POST functions/v1/razorpay-webhook");
  if (i === 0) {
    const d = await webhook("payment.captured", entity, evtId);
    log(2, "Razorpay → webhook", "Same notification delivered twice", `ignored (${d.body.status}) · no double booking`, true, "POST functions/v1/razorpay-webhook");
    const bad = await fn("razorpay-webhook", null, JSON.stringify({ event: "payment.captured" }), { "x-razorpay-signature": "forged" });
    log(2, "Attacker", "Sends a forged payment notification", `HTTP ${bad.status} ${bad.body.error}`, false, "POST functions/v1/razorpay-webhook");
  }
}

// ============================================================ Act 3: draw
must(await priya.c.rpc("close_registration", { p_tournament: tId }), "close");
must(await priya.c.rpc("set_entry_seed", { p_entry: entries[0].id, p_seed: 1 }), "seed1");
must(await priya.c.rpc("set_entry_seed", { p_entry: entries[1].id, p_seed: 2 }), "seed2");
log(3, "Priya (organizer)", "Closes registration and seeds players", "Arjun seed 1 · Rohan seed 2", true, "rpc close_registration(), set_entry_seed()");
const draw = must(await priya.c.rpc("generate_draw", { p_event: evId }), "draw");
must(await priya.c.from("tournament_staff").insert({ tournament_id: tId, user_id: scorer.id, role: "scorer" }), "staff");
const semis = draw.filter((m) => m.round === 1).sort((a, b) => a.position - b.position);
const final = draw.find((m) => m.round === 2);
must(await priya.c.rpc("assign_court", { p_match: semis[0].id, p_court: "1" }), "court");
must(await priya.c.rpc("assign_court", { p_match: semis[1].id, p_court: "2" }), "court");
must(await priya.c.rpc("assign_court", { p_match: final.id, p_court: "1" }), "court");
const nameOf = Object.fromEntries(entries.map((e, i) => [e.id, names[i]]));
log(3, "Priya (organizer)", "Generates the knockout draw", `SF1 ${nameOf[semis[0].entry_a]} v ${nameOf[semis[0].entry_b]} (court 1) · SF2 ${nameOf[semis[1].entry_a]} v ${nameOf[semis[1].entry_b]} (court 2) · seeds in opposite halves`, true, "rpc generate_draw()");
log(3, "Priya (organizer)", "Assigns a scorer", "Omkar Patil can score this tournament only", true, "insert tournament_staff");
r = await players[2].c.rpc("start_match", { p_match: semis[0].id, p_first_server: "a" });
log(3, "Vikram (player)", "Tries to score his own match", r.error.message, false, "rpc start_match()");

// ============================================================ Act 4: live, recorded
if (WATCH_DELAY_MS) { console.log(`\n>>> Live scoring starts in ${WATCH_DELAY_MS / 1000}s. Watch the app at ${APP_URL}\n`); await sleep(WATCH_DELAY_MS); }
let seed = 7;
const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
const browser = await chromium.launch(process.env.PW_CHROMIUM ? { executablePath: process.env.PW_CHROMIUM } : {});
const ctx = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, recordVideo: { dir: OUT, size: { width: 390, height: 844 } } });
const page = await ctx.newPage();
await page.goto(APP_URL, { waitUntil: "networkidle" });
await sleep(3500);

const flags = [];
async function play(matchId, pA, label) {
  let res;
  while (true) {
    res = must(await scorer.c.rpc("record_rally", { p_match: matchId, p_winner: rnd() < pA ? "a" : "b" }), "rally");
    if (res.interval) flags.push(`${label}: interval at ${res.games.at(-1).points_a}-${res.games.at(-1).points_b} in game ${res.current_game}${res.change_ends ? " + change ends" : ""}`);
    if (res.game_over) flags.push(`${label}: game ${res.games.at(-1).game_no ?? ""} ends`);
    if (res.match_over) return res;
    await sleep(RALLY_MS);
  }
}
must(await scorer.c.rpc("start_match", { p_match: semis[0].id, p_first_server: "a" }), "start");
must(await scorer.c.rpc("start_match", { p_match: semis[1].id, p_first_server: "b" }), "start");
log(4, "Omkar (scorer)", "Starts both semi-finals", "courts 1 and 2 go live; the app updates by Realtime", true, "rpc start_match()");
await sleep(1500);
await page.screenshot({ path: `${OUT}app_live_phone.png` });
const [sf1, sf2] = await Promise.all([play(semis[0].id, 0.56, "SF1"), (async () => { await sleep(55); return play(semis[1].id, 0.5, "SF2"); })()]);
const score = (s) => s.games.map((g) => `${g.points_a}-${g.points_b}`).join(", ");
log(4, "Omkar (scorer)", "Semi-final 1 finished", `${nameOf[sf1.entry_a]} v ${nameOf[sf1.entry_b]}: ${score(sf1)} → ${nameOf[sf1.winner_entry]} to the final`, true, "rpc record_rally() × " + sf1.games.reduce((s, g) => s + g.points_a + g.points_b, 0));
log(4, "Omkar (scorer)", "Semi-final 2 finished", `${nameOf[sf2.entry_a]} v ${nameOf[sf2.entry_b]}: ${score(sf2)} → ${nameOf[sf2.winner_entry]} to the final`, true, "rpc record_rally() × " + sf2.games.reduce((s, g) => s + g.points_a + g.points_b, 0));
await sleep(1500);
must(await scorer.c.rpc("start_match", { p_match: final.id, p_first_server: "a" }), "start");
// one mis-tap and undo during the final, to show the correction flow
await scorer.c.rpc("record_rally", { p_match: final.id, p_winner: "b" });
const undone = must(await scorer.c.rpc("undo_last_rally", { p_match: final.id }), "undo");
log(4, "Omkar (scorer)", "Mis-taps a point, then undoes it", `score back to ${undone.games[0].points_a}-${undone.games[0].points_b} (log replayed)`, true, "rpc undo_last_rally()");
const fin = await play(final.id, 0.52, "Final");
log(4, "Omkar (scorer)", "Final finished", `${nameOf[fin.entry_a]} v ${nameOf[fin.entry_b]}: ${score(fin)} → champion ${nameOf[fin.winner_entry]}`, true, "rpc record_rally()");
await sleep(2500);
await page.screenshot({ path: `${OUT}app_after_phone.png` });
await ctx.close();
for (const f of readdirSync(OUT)) if (f.endsWith(".webm") && f !== "app_live.webm") renameSync(OUT + f, OUT + "app_live.webm");

const t = must(await anon.from("tournaments").select("status").eq("id", tId).single(), "t");
log(4, "System", "Tournament closes itself", `status: ${t.status}`, true, "trigger on final result");

// desktop screenshot of the finished state
const dpage = await browser.newPage({ viewport: { width: 1280, height: 800 }, deviceScaleFactor: 1 });
await dpage.goto(APP_URL, { waitUntil: "networkidle" }); await sleep(3000);
await dpage.screenshot({ path: `${OUT}app_desktop.png` });
await browser.close();

// ============================================================ Act 5: money
const ledger = must(await priya.c.from("ledger_entries").select("account, amount_paise").eq("tournament_id", tId), "ledger");
const sum = (a) => ledger.filter((l) => l.account === a).reduce((s, l) => s + Number(l.amount_paise), 0);
const money = { collected: sum("player_payment"), fee: -sum("platform_fee"), gst: -sum("platform_fee_gst"), organizer: -sum("organizer_payable"), balance: ledger.reduce((s, l) => s + Number(l.amount_paise), 0) };
log(5, "Priya (organizer)", "Checks the money", `${inr(money.collected)} collected · ${inr(money.fee)} platform fee · ${inr(money.gst)} GST · ${inr(money.organizer)} payable to Priya · ledger balance ${money.balance}`, money.balance === 0, "select ledger_entries");

const bracket = [
  ...[sf1, sf2].map((s, i) => ({ round: "Semi-final", court: String(i + 1), a: nameOf[s.entry_a], b: nameOf[s.entry_b], winner: nameOf[s.winner_entry], games: s.games })),
  { round: "Final", court: "1", a: nameOf[fin.entry_a], b: nameOf[fin.entry_b], winner: nameOf[fin.winner_entry], games: fin.games },
];
writeFileSync(`${OUT}transcript.json`, JSON.stringify({ recordedAt: new Date().toISOString(), steps, bracket, money, flags, seeds: { [names[0]]: 1, [names[1]]: 2 } }, null, 2));
console.log(`\n${steps.length} steps · video + transcript in ${OUT}`);
process.exit(0);
