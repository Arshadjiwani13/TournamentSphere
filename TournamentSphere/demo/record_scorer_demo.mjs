// Scorer + spectator demo against the local backend, recorded side by side.
//  1. Setup through the real APIs: organizer creates a free Open Singles event,
//     4 players enter, draw is made, Omkar (+91 99990 00006) is assigned as scorer.
//  2. Scorer phone: sign in → "Matches to score" → semi-final → who serves → score
//     points by tapping (incl. a mis-tap + undo), interval, change of ends, match point.
//  3. Spectator phone: home → Live now card → read-only scoreboard updating live.
// Prerequisites: fresh local stack (supabase db reset), app built and served at
// APP_URL, SUPABASE_ANON_KEY / SUPABASE_SERVICE_ROLE_KEY exported.
// SETUP_ONLY=1 stops after setup so you can score by hand.
// Output: out/scorer/{scorer,spectator}.webm, side_by_side.mp4 (needs ffmpeg), *.png
import { createClient } from "@supabase/supabase-js";
import { randomUUID } from "node:crypto";
import { createRequire } from "node:module";
import { mkdirSync, readdirSync, renameSync, existsSync } from "node:fs";
import { execFileSync } from "node:child_process";

const require = createRequire(import.meta.url);
const { chromium } = require("playwright");

const API = "http://127.0.0.1:54321";
const APP_URL = process.env.APP_URL ?? "http://localhost:8765";
const TAP_MS = Number(process.env.TAP_MS ?? 260);
const OUT = new URL("./out/scorer/", import.meta.url).pathname;
mkdirSync(OUT, { recursive: true });
const opts = { auth: { persistSession: false, autoRefreshToken: false } };
const must = (r, what) => { if (r.error) throw new Error(`${what}: ${r.error.message}`); return r.data; };

async function signIn(phone) {
  const c = createClient(API, process.env.SUPABASE_ANON_KEY, opts);
  must(await c.auth.signInWithOtp({ phone }), "otp");
  const { data } = await c.auth.verifyOtp({ phone, token: "123456", type: "sms" });
  return { c, id: data.user.id };
}

// ---------------------------------------------------------------- setup (API)
const org = await signIn("+919999000001");
await org.c.from("profiles").update({ full_name: "Priya Deshpande", gender: "female", date_of_birth: "1988-06-01" }).eq("id", org.id);
must(await org.c.rpc("become_organizer"), "organizer");
const venueId = randomUUID(), tId = randomUUID(), evId = randomUUID();
must(await org.c.from("venues").insert({ id: venueId, name: "Kharadi Sports Hub", city: "Pune", courts: 4, location: "SRID=4326;POINT(73.9466 18.5513)" }), "venue");
const day = new Date(Date.now() + 7 * 864e5).toISOString().slice(0, 10);
must(await org.c.from("tournaments").insert({ id: tId, name: "Kharadi Smash Open 2027", venue_id: venueId, start_date: day, end_date: day }), "tournament");
must(await org.c.from("tournament_events").insert({ id: evId, tournament_id: tId, category: "OS", name: "Open Singles", max_entries: 8 }), "event");
must(await org.c.rpc("open_registration", { p_tournament: tId }), "open");
const names = ["Arjun Mehta", "Rohan Kulkarni", "Vikram Shah", "Neel Joshi"];
const entries = [];
for (let i = 0; i < 4; i++) {
  const p = await signIn(`+91999900000${i + 2}`);
  await p.c.from("profiles").update({ full_name: names[i], gender: "male", date_of_birth: "1995-01-01" }).eq("id", p.id);
  entries.push(must(await p.c.rpc("register_entry", { p_event: evId }), "register"));
}
must(await org.c.rpc("close_registration", { p_tournament: tId }), "close");
for (let i = 0; i < 4; i++) must(await org.c.rpc("set_entry_seed", { p_entry: entries[i].id, p_seed: i + 1 }), "seed");
const draw = must(await org.c.rpc("generate_draw", { p_event: evId }), "draw");
const sf1 = draw.find((m) => m.round === 1 && m.position === 1);
const sf2 = draw.find((m) => m.round === 1 && m.position === 2);
must(await org.c.rpc("assign_court", { p_match: sf1.id, p_court: "1" }), "court");
must(await org.c.rpc("assign_court", { p_match: sf2.id, p_court: "2" }), "court");
const scorer = await signIn("+919999000006");
const scorerSignedInAt = Date.now();
await scorer.c.from("profiles").update({ full_name: "Omkar Patil", gender: "male", date_of_birth: "1990-02-02" }).eq("id", scorer.id);
must(await org.c.from("tournament_staff").insert({ tournament_id: tId, user_id: scorer.id, role: "scorer" }), "staff");
console.log("✔ setup: draw made, Omkar assigned as scorer (SF1 Arjun Mehta v Neel Joshi, court 1)");
if (process.env.SETUP_ONLY) {
  console.log(`\nReady. Open ${APP_URL} → Sign in with 99990 00006, code 123456 → scoreboard icon (Matches to score).`);
  console.log(`Spectators: open ${APP_URL} on another device/tab and tap the Live now card once a match starts.`);
  process.exit(0);
}

// ---------------------------------------------------------------- browsers
const browser = await chromium.launch(process.env.PW_CHROMIUM ? { executablePath: process.env.PW_CHROMIUM } : {});
const phone = (dir) => browser.newContext({
  viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, timezoneId: "Asia/Kolkata", locale: "en-IN",
  recordVideo: { dir, size: { width: 390, height: 844 } },
});
mkdirSync(`${OUT}s`, { recursive: true }); mkdirSync(`${OUT}v`, { recursive: true });
const [sCtx, vCtx] = await Promise.all([phone(`${OUT}s`), phone(`${OUT}v`)]);
const [S, V] = await Promise.all([sCtx.newPage(), vCtx.newPage()]);
const errors = [];
for (const [n, p] of [["scorer", S], ["spectator", V]]) p.on("pageerror", (e) => errors.push(`${n}: ${e.message}`));

const btn = (p, name) => p.getByRole("button", { name }).first();
const see = (p, text, timeout = 15000) => p.locator("flt-semantics").filter({ hasText: text })
  .or(p.locator(`[aria-label*="${text}"]`)).first().waitFor({ timeout });
const wait = (ms) => new Promise((r) => setTimeout(r, ms));
async function open(p) {
  await p.goto(APP_URL, { waitUntil: "networkidle" });
  await p.locator("flt-semantics-placeholder").dispatchEvent("click");
  await see(p, "Near you");
}
await Promise.all([open(S), open(V)]);
await wait(1200);

// scorer signs in
await btn(S, "Sign in").click();
await see(S, "Sign in with your mobile number");
await S.getByRole("textbox").first().click();
await S.keyboard.type("9999000006", { delay: 40 });
// Phone OTP allows one code per number every 5 s; setup just used this number.
await wait(Math.max(0, 6500 - (Date.now() - scorerSignedInAt)));
await btn(S, "Send code").click();
await see(S, "Enter the code");
await S.getByRole("textbox").first().click();
await S.keyboard.type("123456", { delay: 40 });
await btn(S, "Verify and sign in").click();
await btn(S, "Matches to score").waitFor({ timeout: 15000 });
await wait(800);
await btn(S, "Matches to score").click();
await see(S, "Ready to start");
await wait(1000);
await S.screenshot({ path: `${OUT}01_scorer_list.png` });
await btn(S, /Arjun Mehta v Neel Joshi/).click();
await see(S, "Who serves first?");
await wait(800);
await btn(S, "Arjun Mehta").click();
await wait(400);
await S.screenshot({ path: `${OUT}02_who_serves.png` });
await btn(S, "Start match").click();
console.log("✔ scorer signed in, opened the semi-final, Arjun serves first");

// spectator opens the live card
await btn(V, /Open Singles/).waitFor({ timeout: 20000 });
await wait(600);
await btn(V, /Open Singles/).click();
await see(V, "Semi-final");
console.log("✔ spectator opened Live now → scoreboard");

const point = (who) => btn(S, new RegExp(`^Point to ${who}`));
async function play(seq) {
  for (const ch of seq) {
    await point(ch === "a" ? "Arjun" : "Neel").click();
    await wait(TAP_MS);
  }
}
// Game 1: 8-5 interval, Neel comes back, Arjun takes it 15-12
await play("aababaaabab" + "a");          // 8-4 → interval at 8
await wait(1500);
await play("bbabbbab" + "aa" + "bba" + "a");  // ...
await S.screenshot({ path: `${OUT}03_scorer_game_point.png` });
await play("a");
await wait(1800);
await S.screenshot({ path: `${OUT}04_scorer_game_over.png` });
await V.screenshot({ path: `${OUT}05_spectator_game_over.png` });
console.log("✔ game 1 done; ends changed on screen");

// Game 2 with a mis-tap corrected by Undo
await play("aabab");
await point("Neel").click();
await wait(700);
await btn(S, "Undo last point").click();
await see(S, "Last point undone");
await wait(900);
console.log("✔ mis-tap undone");
await play("ababaabbaab" + "aaaaa");   // 14-7: match point
await wait(600);
await S.screenshot({ path: `${OUT}06_scorer_match_point.png` });
await play("a");
await see(S, "Arjun Mehta wins", 20000);
await see(V, "Arjun Mehta wins", 20000);
await wait(2500);
await S.screenshot({ path: `${OUT}07_scorer_finished.png` });
await V.screenshot({ path: `${OUT}08_spectator_finished.png` });
console.log("✔ match over on both phones");

await Promise.all([sCtx.close(), vCtx.close()]);
await browser.close();
for (const [d, name] of [["s", "scorer"], ["v", "spectator"]]) {
  const f = readdirSync(`${OUT}${d}`).find((x) => x.endsWith(".webm"));
  if (f) renameSync(`${OUT}${d}/${f}`, `${OUT}${name}.webm`);
}

// Check the result in the database through the API
const st = must(await org.c.rpc("match_state", { p_match: sf1.id }), "state");
const fin = must(await org.c.from("matches").select("entry_a, status").eq("event_id", evId).eq("round", 2).single(), "final");
const rallies = st.games.reduce((n, g) => n + g.points_a + g.points_b, 0);
console.log(`✔ DB: SF1 ${st.status}, ${st.games.map((g) => `${g.points_a}-${g.points_b}`).join(", ")}, ${rallies} rallies; winner in final slot: ${fin.entry_a === st.winner_entry}`);
console.log(errors.length ? `page errors: ${errors.join(" | ")}` : "no page errors");

// Side-by-side video with labels
const font = ["/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "/usr/share/fonts/dejavu/DejaVuSans-Bold.ttf"].find(existsSync);
const label = (t) => font ? `,pad=iw:ih+44:0:44:white,drawtext=fontfile=${font}:text='${t}':x=(w-tw)/2:y=12:fontsize=22:fontcolor=0x0b6e4f` : "";
try {
  execFileSync("ffmpeg", ["-y", "-v", "error", "-i", `${OUT}scorer.webm`, "-i", `${OUT}spectator.webm`, "-filter_complex",
    `[0]fps=30,scale=390:-2${label("Scorer (court-side)")}[a];[1]fps=30,scale=390:-2${label("Spectator (Live now)")}[b];[a][b]hstack=2:shortest=1,pad=iw+12:ih:6:0:white`,
    "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "26", "-movflags", "+faststart", `${OUT}side_by_side.mp4`]);
  console.log(`✔ video: ${OUT}side_by_side.mp4`);
} catch (e) { console.log("ffmpeg not available or failed; webm files kept", e.message); }
process.exit(0);
