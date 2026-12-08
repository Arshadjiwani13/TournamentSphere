// POST { entry_id } with the player's JWT -> Razorpay order for Checkout.
// The amount is always taken from the database, never from the client.
import { corsHeaders, httpStatusForPg, json } from "../_shared/http.ts";
import { adminClient, userClient } from "../_shared/supabase.ts";
import { createOrder, paymentsMode } from "../_shared/razorpay.ts";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "METHOD_NOT_ALLOWED" }, 405);

  const authHeader = req.headers.get("Authorization");
  if (!authHeader) return json({ error: "AUTH_REQUIRED" }, 401);

  let entryId: string;
  try {
    ({ entry_id: entryId } = await req.json());
    if (typeof entryId !== "string") throw new Error();
  } catch {
    return json({ error: "INVALID_BODY", message: "expected { entry_id }" }, 400);
  }

  const { data: prep, error } = await userClient(authHeader)
    .rpc<Record<string, any>>("prepare_entry_payment", { p_entry: entryId });
  if (error || !prep) {
    return json({ error: error?.message ?? "UNKNOWN" }, httpStatusForPg(error?.code));
  }

  const keyId = Deno.env.get("RAZORPAY_KEY_ID") ?? "rzp_test_mock";
  const respond = (orderId: string) =>
    json({
      provider: "razorpay",
      mode: paymentsMode(),
      key_id: keyId,
      order_id: orderId,
      amount_paise: prep.amount_paise,
      currency: prep.currency,
      description: prep.description,
      entry_id: prep.entry_id,
      pay_by: prep.payment_due_at,
    });

  // Reuse an open order (user retried Checkout) if the amount is unchanged.
  if (prep.existing_order_id && prep.existing_amount_paise === prep.amount_paise) {
    return respond(prep.existing_order_id);
  }

  try {
    const order = await createOrder(prep.amount_paise, prep.entry_id, {
      entry_id: prep.entry_id,
      tournament_id: prep.tournament_id,
    });
    const { error: recErr } = await adminClient().rpc("record_payment_order", {
      p_entry: prep.entry_id,
      p_payer: prep.payer_id,
      p_order_id: order.id,
      p_amount_paise: order.amount,
    });
    if (recErr) return json({ error: recErr.message }, httpStatusForPg(recErr.code));
    return respond(order.id);
  } catch (e) {
    console.error("create-payment-order failed", e);
    return json({ error: "PAYMENT_PROVIDER_ERROR" }, 502);
  }
});
