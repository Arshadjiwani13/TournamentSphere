// DEVELOPMENT ONLY: stands in for the customer paying in Razorpay Checkout.
// Available only when PAYMENTS_MODE=mock. It builds the same payment.captured
// event Razorpay would send, signs it with the webhook secret and delivers it
// to our own razorpay-webhook function, so the real verification, idempotency
// and ledger path runs end to end.
import { corsHeaders, json } from "../_shared/http.ts";
import { adminClient, getUser } from "../_shared/supabase.ts";
import { hmacSha256Hex, paymentsMode } from "../_shared/razorpay.ts";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "METHOD_NOT_ALLOWED" }, 405);
  if (paymentsMode() !== "mock") return json({ error: "NOT_AVAILABLE" }, 404);

  const authHeader = req.headers.get("Authorization");
  const user = authHeader ? await getUser(authHeader) : null;
  if (!user) return json({ error: "AUTH_REQUIRED" }, 401);

  let orderId: string, outcome: string;
  try {
    ({ order_id: orderId, outcome = "success" } = await req.json());
    if (typeof orderId !== "string") throw new Error();
  } catch {
    return json({ error: "INVALID_BODY", message: "expected { order_id, outcome? }" }, 400);
  }

  const { data: payment } = await adminClient().selectOne<
    { id: string; payer_id: string; amount_paise: number; status: string }
  >("payments", `select=id,payer_id,amount_paise,status&provider_order_id=eq.${encodeURIComponent(orderId)}`);
  if (!payment) return json({ error: "NOT_FOUND" }, 404);
  if (payment.payer_id !== user.id) return json({ error: "FORBIDDEN" }, 403);

  const failed = outcome === "failure";
  const entity = {
    id: `pay_mock_${orderId.replace(/^order_mock_/, "")}${failed ? "_f" : ""}`,
    entity: "payment",
    order_id: orderId,
    amount: payment.amount_paise,
    currency: "INR",
    method: "upi",
    status: failed ? "failed" : "captured",
    ...(failed ? { error_description: "Payment declined in mock checkout" } : {}),
  };
  const raw = JSON.stringify({
    entity: "event",
    event: failed ? "payment.failed" : "payment.captured",
    payload: { payment: { entity } },
  });
  const secret = Deno.env.get("RAZORPAY_WEBHOOK_SECRET");
  if (!secret) return json({ error: "NOT_CONFIGURED" }, 500);

  const res = await fetch(`${Deno.env.get("SUPABASE_URL")}/functions/v1/razorpay-webhook`, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      "x-razorpay-signature": await hmacSha256Hex(secret, raw),
      "x-razorpay-event-id": `evt_${entity.id}`,
    },
    body: raw,
  });
  return json({ mode: "mock", webhook_status: res.status, ...(await res.json()) }, res.ok ? 200 : 502);
});
