export const corsHeaders: Record<string, string> = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

export function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

/** Maps Postgres error codes raised by our RPCs to HTTP statuses. */
export function httpStatusForPg(code?: string): number {
  switch (code) {
    case "42501": return 403; // FORBIDDEN / AUTH_REQUIRED
    case "P0002": return 404; // NOT_FOUND
    case "22023": return 422; // invalid argument / ineligible
    case "23505": return 409; // duplicate
    case "55000": return 409; // invalid state
    case "40001": return 409; // stale state
    default: return 500;
  }
}
