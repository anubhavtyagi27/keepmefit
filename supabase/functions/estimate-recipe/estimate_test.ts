import Anthropic from "npm:@anthropic-ai/sdk@1.25.0";
import { assertEquals } from "jsr:@std/assert@1";
import { estimate, RequestSchema } from "./estimate.ts";

/** A client whose transport returns a canned reply, so no key or network is needed. */
function fake(reply: unknown, stopReason = "end_turn") {
  return new Anthropic({
    apiKey: "test",
    fetch: () =>
      Promise.resolve(
        new Response(
          JSON.stringify({
            id: "msg_test",
            type: "message",
            role: "assistant",
            model: "claude-opus-5-6",
            content: [{ type: "text", text: JSON.stringify(reply) }],
            stop_reason: stopReason,
            stop_sequence: null,
            usage: { input_tokens: 1, output_tokens: 1 },
          }),
          { headers: { "Content-Type": "application/json" } },
        ),
      ),
  });
}

const dal = { title: "Dal", ingredients: ["1 cup toor dal"] };
const good = { is_food: true, servings: 4, calories: 210, protein: 12, carbs: 30, fat: 5, fiber: 7 };

Deno.test("returns per-serving values", async () => {
  const { is_food: _, ...expected } = good;
  assertEquals(await estimate(fake(good), dal), expected);
});

Deno.test("keeps the recipe's own serving count", async () => {
  assertEquals((await estimate(fake(good), { ...dal, servings: 2 }))?.servings, 2);
});

Deno.test("rejects non-food, implausible and refused replies", async () => {
  assertEquals(await estimate(fake({ ...good, is_food: false }), dal), null);
  assertEquals(await estimate(fake({ ...good, protein: -1 }), dal), null);
  assertEquals(await estimate(fake({ ...good, calories: 90000 }), dal), null);
  assertEquals(await estimate(fake(good, "refusal"), dal), null);
});

Deno.test("limits the size of a request", () => {
  assertEquals(RequestSchema.safeParse({ title: "x", ingredients: Array(101).fill("salt") }).success, false);
});
