# Rebuild KeepMeFit as a planner-first meal companion

**Date:** 2026-12-24 · **Status:** Current

## Context

The app was a calorie tracker whose input screens mostly showed demo data and
whose server code was not in the repository. The product is now a companion for
the day's meals: recipe library, weekly planner, semi-automatic logging and a
grocery catalogue.

## Decision

- Replace the old screens, services and networking instead of adapting them.
- Put platform-independent logic in `Packages/KeepMeFitCore`.
- Store data on device with SwiftData. Supabase sync comes later.
- Suggest recipe tags with fixed word rules and have the person confirm them.
- Ship 1.0 without grocery store carts, which each store has to approve.

## Why

| Choice | Passed over | Reason |
| --- | --- | --- |
| Fresh app code | Adapting the tracker | Its models and screens assume calorie logging |
| Core package | All code in the app target | Tests run with `swift test`, also on Linux |
| Word rules for tags | A language model | No backend yet; rules work offline and are testable |

## Consequences

- The old code, including its HealthKit permissions and camera preview, is in
  git history before this change. Logging will need HealthKit again.
- Records use UUIDs, `updatedAt` and string tags to ease sync. Deletions are not
  yet tracked, so sync will have to add that.
- Nutrition is only what a recipe publishes. Estimates need the backend.

## Commits

The pull request that adds this note.
