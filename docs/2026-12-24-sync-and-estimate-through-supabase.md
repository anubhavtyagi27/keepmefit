# Sync through Supabase and estimate nutrition on the server

**Date:** 2026-12-24 · **Status:** Current

## Context
The plan was on-device data synced to Supabase, plus estimated nutrition for
recipes published without it. Nothing on a server existed.

## Decision
- One `records` table holds every synced item as JSON, keyed by user, kind and id.
- The app finds its own changes by comparing fingerprints with what it last
  agreed with the server. It receives first, then sends, and a local edit wins.
- Sign in with Apple only, and optional.
- Estimates run in an Edge Function that calls Claude, on request, with a daily cap.
- The app talks to the server through the `KeepMeFitCloud` package.

## Why
| Option | Why not, or why |
|---|---|
| A table per type | Every new field would need a migration and more mapping on both sides |
| Recording each write in the app | Every write site would have to remember; comparing misses none |
| CloudKit | The stated stack is Supabase |
| Model API key in the app | It could be extracted and misused |

## Consequences
- Adding a synced field means changing `SyncSnapshot`, not the database. An
  older app version would drop a field it does not know when it sends an edit.
- The server cannot query inside recipes usefully; that would need new tables.
- If two devices edit the same item between syncs, the later sync wins.
- Nothing runs until a project, its keys and `Cloud.plist` are set up
  (see `supabase/README.md`).
