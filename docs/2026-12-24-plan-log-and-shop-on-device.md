# Plan, log and build the shopping list on device

**Date:** 2026-12-24 · **Status:** Current

## Context

After the recipe library, version 1.0 still needed the weekly planner, meal
logging and groceries.

## Decision

- The planner scores recipes with fixed rules in `KeepMeFitCore`.
- A meal counts only once confirmed. Logs copy the recipe's values.
- The pantry holds rough levels, matched to recipes by ingredient name.
- Reorder hints use shelf life and the number of meals between purchases.
- Product links are saved by pasting. Nothing is fetched from the shop.
- Apple Health is written to, never read, and is off by default.

## Why

| Choice | Passed over | Reason |
| --- | --- | --- |
| Scoring rules | A language model | Offline, testable, no backend |
| Rough pantry levels | Gram counts | Quantities in recipes are too loose to subtract |
| Paste a link | Share extension | An extension needs its own target and app group |

## Consequences

- Ingredient names come from word lists. Unusual and non-English lines match
  poorly.
- Still missing for 1.0: share sheet saving, Supabase sync and sign-in, app
  icon, onboarding, privacy material and nutrition estimates.

## Commits

See the pull request that adds this note.
