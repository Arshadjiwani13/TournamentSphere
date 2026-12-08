// Razorpay webhook receiver.
//  1. verify X-Razorpay-Signature (HMAC-SHA256 of the raw body, webhook secret)
//  2. store the event once (x-razorpay-event-id) for idempotency/audit
//  3. apply the state change through SECURITY DEFINER SQL functions
// Non-2xx responses make Razorpay retry, so processing errors return 500.
import { json } from "../_shared/http.ts";
import { adminClient, type Result } from "../_shared/supabase.ts";
import { hmacSha256Hex, verifyWebhookSignature } from "../_shared/razorpay.ts";

Deno.serve(async (req) => {
  if (req.method !== "POST") return json({ error: "METHOD_NOT_ALLOWED" }, 405);

  const secret = Deno.env.get("RAZORPAY_WEBHOOK_SECRET");
  if (!secret) {
    console.error("RAZORPAY_WEBHOOK_SECRET not configured");
    return json({ error: "NOT_CONFIGURED" }, 500);
  }

  const raw = await req.text();
  if (!(await verifyWebhookSignature(raw, req.headers.get("x-razorpay-signature"), secret))) {
    return json({ error: "INVALID_SIGNATURE" }, 401);
  }

  let payload: any;
  try {
    payload = JSON.parse(raw);
  } catch {
    return json({ error: "INVALID_JSON" }, 400);
  }

  const eventId = req.headers.get("x-razorpay-event-id") ?? `body_${await hmacSha256Hex("dedupe", raw)}`;
  const eventType: string = payload.event ?? "unknown";
  const db = adminClient();

  const key = `provider=eq.razorpay&event_id=eq.${encodeURIComponent(eventId)}`;
  const { error: insErr } = await db.insertIgnoreDuplicates(
    "webhook_events",
    { provider: "razorpay", event_id: eventId, event_type: eventType, payload },
    "provider,event_id",
  );
  if (insErr) return json({ error: insErr.message }, 500);

  const { data: existing } = await db.selectOne<{ processed_at: string | null; result: string | null }>(
    "webhook_events", `select=processed_at,result&${key}`);
  if (existing?.processed_at) {
    return json({ status: "duplicate", result: existing.result });
  }

  let result = "ignored";
  const payment = payload.payload?.payment?.entity;
  const refund = payload.payload?.refund?.entity;

  let rpc: Result<unknown> | null = null;
  switch (eventType) {
    case "payment.captured":
    case "order.paid":
      if (payment?.order_id) {
        rpc = await db.rpc("apply_payment_captured", {
          p_order_id: payment.order_id,
          p_payment_id: payment.id,
          p_amount_paise: payment.amount,
          p_method: payment.method ?? null,
        });
      }
      break;
    case "payment.failed":
      if (payment?.order_id) {
        rpc = await db.rpc("apply_payment_failed", {
          p_order_id: payment.order_id,
          p_payment_id: payment.id,
          p_reason: payment.error_description ?? payment.error_reason ?? "failed",
        });
      }
      break;
    case "refund.processed":
      if (refund?.payment_id) {
        rpc = await db.rpc("apply_refund_processed", {
          p_payment_id: refund.payment_id,
          p_refund_id: refund.id,
          p_amount_paise: refund.amount,
        });
      }
      break;
  }

  if (rpc?.error) {
    console.error("webhook processing failed", eventType, rpc.error);
    return json({ error: "PROCESSING_FAILED" }, 500);
  }
  if (rpc) result = String(rpc.data);

  await db.update("webhook_events", key, { processed_at: new Date().toISOString(), result });

  return json({ status: "processed", result });
});
