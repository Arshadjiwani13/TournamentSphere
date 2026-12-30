// Drives the real Flutter web app (phone size) through the player path against
// the local backend and records it:
//   home → tournament → Register → sign in (phone OTP) → complete profile →
//   register → test checkout → "You're in" → My entries
// Prerequisites: fresh local stack (supabase db reset), functions served with
// PAYMENTS_MODE=mock, app built and served at APP_URL. Output: out/player/*
import { createRequire } from "node:module";
import { mkdirSync, readdirSync, renameSync } from "node:fs";

const require = createRequire(import.meta.url);
const { chromium } = require("playwright");

const APP_URL = process.env.APP_URL ?? "http://localhost:8765";
const STEP_MS = Number(process.env.STEP_MS ?? 900);
const OUT = new URL("./out/player/", import.meta.url).pathname;
mkdirSync(OUT, { recursive: true });

const browser = await chromium.launch(process.env.PW_CHROMIUM ? { executablePath: process.env.PW_CHROMIUM } : {});
const ctx = await browser.newContext({
  viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, timezoneId: "Asia/Kolkata", locale: "en-IN",
  recordVideo: { dir: OUT, size: { width: 390, height: 844 } },
});
const page = await ctx.newPage();
const errors = [];
page.on("pageerror", (e) => errors.push(e.message));
page.on("console", (m) => { if (m.type() === "error") errors.push(m.text().slice(0, 300)); });
page.on("response", (r) => { if (r.url().includes("/functions/v1/") || r.url().includes("/rpc/")) console.log(`   ${r.request().method()} ${r.status()} ${r.url().replace(/^.*?(\/functions\/v1\/|\/rest\/v1\/rpc\/)/, "$1")}`); });
process.on("uncaughtException", async (e) => { try { await page.screenshot({ path: `${OUT}failure.png` }); } catch {} console.log("FAILED:", e.message.split("\n")[0], "| page errors:", errors.join(" | ")); process.exit(1); });
const pause = (ms = STEP_MS) => page.waitForTimeout(ms);
let shot = 0;
const snap = async (name) => page.screenshot({ path: `${OUT}${String(++shot).padStart(2, "0")}_${name}.png` });
const step = (s) => console.log(`✔ ${s}`);

// Flutter draws on a canvas; its accessibility tree exposes buttons and fields.
const btn = (name) => page.getByRole("button", { name }).first();
const field = (name) => page.getByRole("textbox", { name }).first();
const seeText = (text, timeout = 15000) => page.locator("flt-semantics").filter({ hasText: text })
  .or(page.locator(`[aria-label*="${text.replaceAll('"', '\\"')}"]`)).first().waitFor({ timeout });
async function typeInto(name, text) {
  await field(name).click();
  await pause(250);
  await page.keyboard.type(text, { delay: 60 });
}

await page.goto(APP_URL, { waitUntil: "networkidle" });
await page.locator("flt-semantics-placeholder").dispatchEvent("click");
await seeText("Near you");
await pause(1500);
await snap("home");
step("Home: tournaments near Pune, signed out");

await btn(/^Pune Winter Open 2027/).click();
await seeText("Events");
await pause();
await snap("details");
step("Tournament details: events, fees, spots left");

await btn(/^Register$/).click();
await seeText("Sign in with your mobile number");
await pause();
await typeInto(/Mobile number/, "9999000002");
await pause(500);
await snap("sign_in_phone");
await btn("Send code").click();
await seeText("Enter the code");
await typeInto(/6-digit code/, "123456");
await pause(500);
await snap("sign_in_code");
await btn("Verify and sign in").click();
step("Signed in with phone OTP (+91 99990 00002)");

await seeText("Almost there");
await pause();
await typeInto(/Full name/, "Arjun Mehta");
await page.getByRole("radio", { name: "Male" }).first().click();
await btn("Date of birth").click();
await pause(700);
await btn("OK").click();
await pause(600);
await snap("profile");
await btn("Save and continue").click();
step("Profile completed: name, gender, date of birth");

await seeText("Your spot is held for 30 minutes");
await pause();
await snap("register_sheet");
await btn(/Register and pay/).click();
step("Registered for Men's Singles Open (₹500, spot held 30 min)");

await seeText("Test checkout");
await pause();
await snap("checkout");
await btn(/^Pay ₹500$/).click();
await seeText("You're in!", 30000);
await pause(400);
await snap("confirmed");
step("Paid in test checkout → webhook confirmed the entry");
await pause(2500);

await btn("Back").click();
await seeText("Near you");
await pause(600);
await btn("My entries").click();
await seeText("Confirmed · paid");
await pause(1500);
await snap("my_entries");
step("My entries: Confirmed · paid");
await pause(1200);

await ctx.close();
await browser.close();
for (const f of readdirSync(OUT)) if (f.endsWith(".webm") && f !== "player_journey.webm") renameSync(OUT + f, OUT + "player_journey.webm");
console.log(errors.length ? `page errors: ${errors.join(" | ")}` : "no page errors");
console.log(`done → ${OUT}`);
