import { createClient, type SupabaseClient, type User } from "npm:@supabase/supabase-js@2.121.0";

export function json(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

/** The signed-in caller and a client that acts as them, or null. */
export async function signedIn(request: Request): Promise<{ user: User; client: SupabaseClient } | null> {
  const authorization = request.headers.get("Authorization");
  if (!authorization) return null;
  const client = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_ANON_KEY")!, {
    global: { headers: { Authorization: authorization } },
    auth: { persistSession: false },
  });
  const { data, error } = await client.auth.getUser(authorization.replace(/^Bearer /i, ""));
  return error || !data.user ? null : { user: data.user, client };
}
