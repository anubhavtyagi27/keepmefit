import Anthropic from "npm:@anthropic-ai/sdk@1.25.0";
import { json, signedIn } from "../_shared/http.ts";
import { estimate, RequestSchema } from "./estimate.ts";

const anthropic = new Anthropic();

Deno.serve(async (request) => {
  if (request.method !== "POST") return json(405, { error: "Use POST." });
  const caller = await signedIn(request);
  if (!caller) return json(401, { error: "Sign in to get an estimate." });

  const recipe = RequestSchema.safeParse(await request.json().catch(() => null));
  if (!recipe.success) return json(400, { error: "This recipe is too long to estimate." });

  const { data: allowed, error } = await caller.client.rpc("claim_estimate");
  if (error) return json(500, { error: "Could not check your limit. Try again later." });
  if (!allowed) return json(429, { error: "You have reached today's limit of estimates." });

  try {
    const result = await estimate(anthropic, recipe.data);
    return result
      ? json(200, result)
      : json(422, { error: "Could not estimate this recipe from its ingredients." });
  } catch (failure) {
    // The recipe itself is not logged.
    console.error("estimate failed", failure instanceof Anthropic.APIError ? failure.status : failure);
    return json(502, { error: "The estimate service is unavailable. Try again later." });
  }
});
