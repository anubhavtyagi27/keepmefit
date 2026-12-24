# Server

Sync, sign-in and nutrition estimates. The app works without it; it switches on
when `keepmefit/Cloud.plist` has a project URL and publishable key.

| Part | What it does |
|---|---|
| `migrations/` | `records` table (one row per synced item) with row level security, and the daily estimate limit |
| `functions/estimate-recipe` | Asks Claude for per-serving nutrition. 30 a day per person |
| `functions/delete-account` | Removes the caller's account and, by cascade, their rows |

## Set up

1. Create a Supabase project (the Mumbai region is closest to users in India).
2. Authentication > Providers > Apple: enable it and add `com.anubhav.keepmefit` to the client IDs.
3. `supabase link --project-ref <ref>`, then `supabase db push`.
4. `supabase secrets set ANTHROPIC_API_KEY=...`
5. `supabase functions deploy estimate-recipe delete-account`
6. Put the project URL and publishable key in `keepmefit/Cloud.plist`.
7. In Xcode, add the **Sign in with Apple** capability to the app target. It needs
   the paid Apple Developer Program, so it is left out to let a free team run the app.

## Test

    supabase/tests/run.sh      # migration and access rules, in a throwaway Postgres
    supabase/functions/deno.sh # type-check and tests, no API key needed

Both need Docker. Neither touches a real project.
