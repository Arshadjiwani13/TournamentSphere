// Organizer journey in the real app (phone size) against the local backend:
//   Host a tournament → sign in → profile → become organizer → 4-step wizard
//   (basics, venue with coordinates, 2 events) → payout details → [admin verifies]
//   → open registration → [4 players register + pay via API] → close registration
//   → seed → make the draw → assign court → add scorer by phone → money.
// Prerequisites: fresh local stack (supabase db reset), functions served (mock
// payments), app served at APP_URL, SUPABASE_ANON_KEY / SUPABASE_SERVICE_ROLE_KEY.
// Output: out/organizer/organizer_journey.webm/.mp4 and step screenshots.
import { createClient } from "@supabase/supabase-js";
import { createRequire } from "node:module";
import { mkdirSync, readdirSync, renameSync } from "node:fs";
import { execFileSync } from "node:child_process";

const require = createRequire(import.meta.url);
const { chromium } = require("playwright");

const API = "http://127.0.0.1:54321";
const APP_URL = process.env.APP_URL ?? "http://localhost:8765";
const OUT = new URL("./out/organizer/", import.meta.url).pathname;
mkdirSync(OUT, { recursive: true });
const opts = { auth: { persistSession: false, autoRefreshToken: false } };
const admin = createClient(API, process.env.SUPABASE_SERVICE_ROLE_KEY, opts);
const must = (r, what) => { if (r.error) throw new Error(`${what}: ${r.error.message}`); return r.data; };
const wait = (ms) => new Promise((r) => setTimeout(r, ms));
const step = (s) => console.log(`✔ ${s}`);

async function signIn(phone) {
  const c = createClient(API, process.env.SUPABASE_ANON_KEY, opts);
  must(await c.auth.signInWithOtp({ phone }), "otp");
  const { data } = await c.auth.verifyOtp({ phone, token: "123456", type: "sms" });
  return { c, id: data.user.id, token: data.session.access_token };
}
async function fn(name, token, body) {
  const r = await fetch(`${API}/functions/v1/${name}`, { method: "POST",
    headers: { "Content-Type": "application/json", Authorization: `Bearer ${token}` }, body: JSON.stringify(body) });
  return r.json();
}

// ---------------------------------------------------------------- background people (API)
const names = ["Arjun Mehta", "Rohan Kulkarni", "Vikram Shah", "Neel Joshi"];
const players = [];
for (let i = 0; i < 4; i++) {
  const p = await signIn(`+91999900000${i + 2}`);
  await p.c.from("profiles").update({ full_name: names[i], gender: "male", date_of_birth: "1995-01-01" }).eq("id", p.id);
  players.push(p);
}
const scorer = await signIn("+919999000006");
await scorer.c.from("profiles").update({ full_name: "Omkar Patil", gender: "male", date_of_birth: "1990-02-02" }).eq("id", scorer.id);
const adm = await signIn("+919999000009");
await admin.from("profiles").update({ roles: ["player", "admin"], full_name: "Platform admin" }).eq("id", adm.id);
step("background: 4 players, a scorer and a platform admin have accounts");
await wait(5500); // SMS OTP rate limit before Priya signs in on the phone

// ---------------------------------------------------------------- browser
const browser = await chromium.launch(process.env.PW_CHROMIUM ? { executablePath: process.env.PW_CHROMIUM } : {});
const ctx = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, timezoneId: "Asia/Kolkata",
  locale: "en-IN", recordVideo: { dir: OUT, size: { width: 390, height: 844 } } });
const P = await ctx.newPage();
const errors = [];
P.on("pageerror", (e) => errors.push(e.message));
process.on("uncaughtException", async (e) => {
  try { await P.screenshot({ path: `${OUT}failure.png` }); } catch {}
  console.log("FAILED:", String(e.message).split("\n")[0]); process.exit(1);
});
let shot = 0;
const snap = (n) => P.screenshot({ path: `${OUT}${String(++shot).padStart(2, "0")}_${n}.png` });
const see = (text, timeout = 15000) => P.locator("flt-semantics").filter({ hasText: text })
  .or(P.locator(`[aria-label*="${text}"]`)).first().waitFor({ timeout });

/** Finds a control by accessible name, scrolling the Flutter view if needed. */
async function control(name, roles = ["button", "checkbox", "radio", "menuitem", "textbox", "tab"], { scroll = true } = {}) {
  for (let i = 0; i < 14; i++) {
    for (const role of roles) {
      const loc = P.getByRole(role, { name }).first();
      if (await loc.count() && await loc.isVisible()) return loc;
    }
    if (!scroll) break;
    await P.mouse.move(195, 520);
    await P.mouse.wheel(0, i < 10 ? 300 : -900);
    await wait(250);
  }
  throw new Error(`control not found: ${name}`);
}
const tap = async (name, roles) => { await (await control(name, roles)).click(); await wait(500); };
async function type(name, text) {
  const f = await control(name, ["textbox"]);
  await f.click();
  await wait(150);
  await P.keyboard.press("Control+A");
  await P.keyboard.type(text, { delay: 35 });
  await wait(250);
}
async function scrollTop() { await P.mouse.move(195, 420); for (let i = 0; i < 6; i++) { await P.mouse.wheel(0, -1200); await wait(120); } }

await P.goto(APP_URL, { waitUntil: "networkidle" });
await P.locator("flt-semantics-placeholder").dispatchEvent("click");
await see("Near you");
await wait(1200);
await snap("home");

// sign in from "Host a tournament"
await tap("Host a tournament");
await see("Sign in with your mobile number");
await type(/Mobile number/, "9999000001");
await tap("Send code");
await see("Enter the code");
await type(/6-digit code/, "123456");
await tap("Verify and sign in");
await see("Almost there");
await type(/Full name/, "Priya Deshpande");
await tap("Female", ["radio"]);
await tap("Date of birth");
await tap("OK");
await tap("Save and continue");
step("Priya signs in from Host a tournament and completes her profile");

await see("Run your tournament here");
await wait(800);
await snap("become_organizer");
await tap("Become an organizer");
await see("Your tournaments");
step("becomes an organizer");
await tap(/Create tournament/);

// wizard: basics
await see("Basics");
await type(/Tournament name/, "Kharadi Smash Open 2027");
await type(/Description/, "Shuttles provided. Trophies for winners and runners-up.");
await wait(400);
await snap("wizard_basics");
await tap("Continue");
// venue
await type(/Venue name/, "Kharadi Sports Hub");
await type(/Address/, "EON IT Park Road, Kharadi");
await type(/Exact location/, "18.5513, 73.9466");
await snap("wizard_venue");
await tap("Continue");
// events
await tap("Add event");
await see("Event name");
await type(/Fee per player/, "500");
await snap("wizard_event");
await tap(/^Add event$/);
await tap("Add event");
await see("Event name");
await tap("Mixed Doubles");
await type(/Fee per pair/, "0");
await tap(/^Add event$/);
await wait(500);
await snap("wizard_events");
await tap("Continue");
await see("Review");
await wait(600);
await snap("wizard_review");
await tap("Create as draft");
await see("Draft (not visible to players)");
step("wizard: basics → venue (exact coordinates) → MS ₹500 + XD free → created as draft");
await wait(800);
await snap("manage_draft");

// payouts
await tap("Add payout details");
await see("Receive by UPI");
await type(/Legal name/, "Kharadi Smash Club");
await type(/UPI ID/, "kharadismash@okbank");
await type(/PAN last 4/, "432K");
await tap("Save for review");
await see("Under review");
await wait(900);
await snap("payout_pending");
const priyaId = must(await admin.from("profiles").select("id").eq("phone", "919999000001").single(), "priya").id;
must(await adm.c.rpc("admin_set_kyc_status", { p_organizer: priyaId, p_status: "verified" }), "kyc");
step("payout details submitted (pending) → platform admin verifies them");
await tap("Back");
await see("Ready to open registration");
await wait(600);
await tap("Open registration");
await see("Registration is open");
step("registration opened");
await wait(800);
await snap("registration_open");

// players register and pay (API) while Priya watches
const tId = must(await admin.from("tournaments").select("id").eq("name", "Kharadi Smash Open 2027").single(), "t").id;
const ms = must(await admin.from("tournament_events").select("id").eq("tournament_id", tId).eq("category", "MS").single(), "ms").id;
for (const p of players) {
  const e = must(await p.c.rpc("register_entry", { p_event: ms }), "register");
  const o = await fn("create-payment-order", p.token, { entry_id: e.id });
  await fn("mock-payment-complete", p.token, { order_id: o.order_id });
}
step("4 players register for Men's Singles and pay ₹500 each (via the APIs)");

// close, seed, draw
await tap("Close registration");
await see("Close registration?");
await tap(/^Close$/);
await see("Registration is closed");
await wait(800);
await snap("entries");
await tap("No seed");
await tap("Seed 1", ["menuitem", "button", "option"]);
await wait(800);
step("registration closed; entries with phone numbers; Arjun seeded 1");
await tap("Make the draw");
await see("Draw made for Men's Singles Open");
await wait(900);
await snap("draw");
step("draw made");
await tap(/Arjun Mehta v /);
await see("Court");
await tap(/^1$/);
await see("Court 1 assigned");
step("court 1 assigned to semi-final 1");

// scorer + money
await type(/Mobile number/, "9999000006");
await tap(/^Add$/);
await see("Omkar Patil added as scorer");
await wait(900);
await snap("scorer_added");
step("Omkar added as scorer by phone number");
await see("Due to you");
await wait(1200);
await snap("money");
step("money: ₹2,000 collected, ₹1,882 due to Priya");
await wait(1500);

await ctx.close();
await browser.close();
for (const f of readdirSync(OUT)) if (f.endsWith(".webm") && f !== "organizer_journey.webm") renameSync(OUT + f, OUT + "organizer_journey.webm");

// verify in the database (service role)
const t = must(await admin.from("tournaments").select("status, visibility, venues(name, city, courts)").eq("id", tId).single(), "t");
const evs = must(await admin.from("tournament_events").select("name, entry_fee_paise, scoring_preset, status").eq("tournament_id", tId).order("name"), "events");
const ents = must(await admin.from("entries").select("status, seed").eq("event_id", ms), "entries");
const mts = must(await admin.from("matches").select("round, court, status").eq("event_id", ms).order("round"), "matches");
const staff = must(await admin.from("tournament_staff").select("role").eq("tournament_id", tId), "staff");
const ledger = must(await admin.from("ledger_entries").select("account, amount_paise").eq("tournament_id", tId), "ledger");
const sum = (a) => ledger.filter((l) => !a || l.account === a).reduce((n, l) => n + Number(l.amount_paise), 0);
console.log(`✔ DB: tournament ${t.status} at ${t.venues.name}, ${t.venues.city} (${t.venues.courts} courts)`);
console.log(`✔ DB: events ${evs.map((e) => `${e.name} ₹${e.entry_fee_paise / 100} ${e.scoring_preset} ${e.status}`).join(" | ")}`);
console.log(`✔ DB: entries ${ents.filter((e) => e.status === "confirmed").length} confirmed, seeds ${ents.filter((e) => e.seed).map((e) => e.seed)}`);
console.log(`✔ DB: matches ${mts.map((m) => `R${m.round}:${m.status}${m.court ? "@c" + m.court : ""}`).join(" ")}; staff ${staff.map((x) => x.role)}`);
console.log(`✔ DB: ledger collected ₹${sum("player_payment") / 100}, payable ₹${-sum("organizer_payable") / 100}, balance ${sum()}`);
console.log(errors.length ? `page errors: ${errors.join(" | ")}` : "no page errors");
try {
  execFileSync("ffmpeg", ["-y", "-v", "error", "-i", `${OUT}organizer_journey.webm`, "-vf", "fps=30,scale=390:-2", "-c:v", "libx264",
    "-pix_fmt", "yuv420p", "-crf", "26", "-movflags", "+faststart", `${OUT}organizer_journey.mp4`]);
  console.log(`✔ video: ${OUT}organizer_journey.mp4`);
} catch (e) { console.log("ffmpeg failed", e.message); }
process.exit(0);
