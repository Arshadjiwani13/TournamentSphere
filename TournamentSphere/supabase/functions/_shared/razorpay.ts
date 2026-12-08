// Minimal Razorpay client: Orders API + signature checks.
// PAYMENTS_MODE=mock creates local fake orders (no network) for development/CI.

const encoder = new TextEncoder();

export interface RazorpayOrder {
  id: string;
  amount: number;
  currency: string;
  receipt: string;
  status: string;
}

export function paymentsMode(): "mock" | "live" {
  return Deno.env.get("PAYMENTS_MODE") === "live" ? "live" : "mock";
}

export async function createOrder(
  amountPaise: number,
  receipt: string,
  notes: Record<string, string>,
): Promise<RazorpayOrder> {
  if (!Number.isInteger(amountPaise) || amountPaise < 100) {
    throw new Error("Razorpay minimum order amount is 100 paise");
  }
  if (paymentsMode() === "mock") {
    return {
      id: `order_mock_${crypto.randomUUID().replaceAll("-", "").slice(0, 14)}`,
      amount: amountPaise,
      currency: "INR",
      receipt,
      status: "created",
    };
  }
  const keyId = Deno.env.get("RAZORPAY_KEY_ID")!;
  const keySecret = Deno.env.get("RAZORPAY_KEY_SECRET")!;
  const res = await fetch("https://api.razorpay.com/v1/orders", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      Authorization: "Basic " + btoa(`${keyId}:${keySecret}`),
    },
    body: JSON.stringify({ amount: amountPaise, currency: "INR", receipt, notes }),
  });
  if (!res.ok) {
    throw new Error(`Razorpay order creation failed: ${res.status} ${await res.text()}`);
  }
  return await res.json() as RazorpayOrder;
}

export async function hmacSha256Hex(secret: string, message: string): Promise<string> {
  const key = await crypto.subtle.importKey(
    "raw", encoder.encode(secret), { name: "HMAC", hash: "SHA-256" }, false, ["sign"],
  );
  const sig = await crypto.subtle.sign("HMAC", key, encoder.encode(message));
  return Array.from(new Uint8Array(sig)).map((b) => b.toString(16).padStart(2, "0")).join("");
}

export function timingSafeEqual(a: string, b: string): boolean {
  const x = encoder.encode(a);
  const y = encoder.encode(b);
  if (x.length !== y.length) return false;
  let diff = 0;
  for (let i = 0; i < x.length; i++) diff |= x[i] ^ y[i];
  return diff === 0;
}

/** Webhook: HMAC-SHA256 of the RAW body with the webhook secret. */
export async function verifyWebhookSignature(rawBody: string, signature: string | null,
                                             secret: string): Promise<boolean> {
  if (!signature) return false;
  return timingSafeEqual(await hmacSha256Hex(secret, rawBody), signature);
}
