# Let the plan and reminders do the data entry

**Date:** 2026-12-24 · **Status:** Current

## Context
Logging, recipes and groceries worked but were separate: each needed its own
typing, and nothing prompted anyone to plan or log.

## Decision
| From | Leads to |
|---|---|
| A planned meal | One-tap confirm, one or all at once, also from the notification |
| A typed meal that is new | Offer to save it as a recipe |
| A recipe with unknown ingredients | Sort them into pantry, shopping list or catalogue |
| A product name | A guess at which ingredient it is |

Reminders are local notifications, scheduled only when there is something to do:
a morning menu and an evening check-in on planned days, and a weekly nudge when
next week is thin. Daily ones stop after a week without opening the app.
`keepmefit://` links open the same entry screens.

## Why
Server push was not needed: everything a reminder depends on is on the phone.
Fixed daily reminders were passed over because they are soon ignored.

## Consequences
- The schedule is rebuilt when the app is opened or left, or a reminder is answered.
- Logic for when to remind is in `ReminderSchedule`, which is tested.
- `keepmefitTests` runs weeks of use against the real store code.
