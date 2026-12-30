// Dependency-free PostgREST client (no npm/CDN imports => fast cold starts and
// no third-party fetch at boot). Only what the payment functions need.

function env(...names: string[]): string {
  for (const n of names) {
    const v = Deno.env.get(n);
    if (v) return v;
  }
  throw new Error(`Missing environment variable: ${names.join(" | ")}`);
}

export interface PgError { code?: string; message: string; details?: unknown; hint?: unknown }
export interface Result<T> { data: T | null; error: PgError | null }

export class Rest {
  constructor(private apiKey: string, private bearer: string) {}

  private async req<T>(method: string, path: string, body?: unknown,
                       extra: Record<string, string> = {}): Promise<Result<T>> {
    const res = await fetch(`${env("SUPABASE_URL")}/rest/v1/${path}`, {
      method,
      headers: {
        apikey: this.apiKey,
        Authorization: this.bearer,
        "Content-Type": "application/json",
        ...extra,
      },
      body: body === undefined ? undefined : JSON.stringify(body),
    });
    const text = await res.text();
    const parsed = text ? JSON.parse(text) : null;
    if (!res.ok) {
      return { data: null, error: parsed ?? { message: `HTTP ${res.status}` } };
    }
    return { data: parsed as T, error: null };
  }

  rpc<T = unknown>(fn: string, args: Record<string, unknown>): Promise<Result<T>> {
    return this.req<T>("POST", `rpc/${fn}`, args);
  }

  insertIgnoreDuplicates(table: string, row: Record<string, unknown>, onConflict: string) {
    return this.req("POST", `${table}?on_conflict=${onConflict}`, row,
                    { Prefer: "resolution=ignore-duplicates,return=minimal" });
  }

  selectOne<T>(table: string, query: string): Promise<Result<T>> {
    return this.req<T>("GET", `${table}?${query}`, undefined,
                       { Accept: "application/vnd.pgrst.object+json" });
  }

  update(table: string, query: string, patch: Record<string, unknown>) {
    return this.req("PATCH", `${table}?${query}`, patch, { Prefer: "return=minimal" });
  }
}

/** Acts as the calling user (RLS applies). */
export function userClient(authHeader: string): Rest {
  return new Rest(env("SUPABASE_ANON_KEY", "SUPABASE_PUBLISHABLE_KEY"), authHeader);
}

/** Service role (bypasses RLS). Server-side only. */
export function adminClient(): Rest {
  const key = env("SUPABASE_SERVICE_ROLE_KEY", "SUPABASE_SECRET_KEY");
  return new Rest(key, `Bearer ${key}`);
}

/** Resolves the calling user from their JWT (null if invalid). */
export async function getUser(authHeader: string): Promise<{ id: string } | null> {
  const res = await fetch(`${env("SUPABASE_URL")}/auth/v1/user`, {
    headers: { apikey: env("SUPABASE_ANON_KEY", "SUPABASE_PUBLISHABLE_KEY"), Authorization: authHeader },
  });
  if (!res.ok) return null;
  const u = await res.json();
  return u?.id ? { id: u.id } : null;
}
