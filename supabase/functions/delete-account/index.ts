import { createClient } from "npm:@supabase/supabase-js@2.121.0";
import { json, signedIn } from "../_shared/http.ts";

// Removes the caller's account. Their rows go with it (on delete cascade).
Deno.serve(async (request) => {
  if (request.method !== "POST") return json(405, { error: "Use POST." });
  const caller = await signedIn(request);
  if (!caller) return json(401, { error: "Sign in first." });

  const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, {
    auth: { persistSession: false },
  });
  const { error } = await admin.auth.admin.deleteUser(caller.user.id);
  return error ? json(500, { error: "Could not delete the account. Try again later." }) : json(200, {});
});
