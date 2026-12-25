# KeepMeFit

A meal companion for iOS. It keeps your recipes, plans the week's cooking and
logs meals from that plan.

The recipe library, weekly planner, meal logging, pantry, shopping list and
product catalogue are in place. Accounts, sync and nutrition estimates switch on
once a server is set up (see [supabase/README.md](supabase/README.md)). Store
carts come later.

## Outside the app

Widgets (today's meals, shopping list), a cooking Live Activity in the Dynamic Island, Control Center buttons and Siri shortcuts. `Shared/` is compiled into both the app and `Widgets/`.

## Requirements

- Xcode 26 or later
- iOS 26 or later

Open `keepmefit.xcodeproj`, choose a simulator or device and press ⌘R.

## Layout

| Path | Contents |
| --- | --- |
| `keepmefit/` | The SwiftUI app: SwiftData storage, screens and Apple Health |
| `Packages/KeepMeFitCore/` | Recipe model, Mela and web import, planner, grocery and sync logic, with tests |
| `Packages/KeepMeFitCloud/` | Server client |
| `ShareExtension/` | Saving links from other apps |
| `supabase/` | Database migration and Edge Functions |
| `publishing/` | Drafts of the privacy policy and store listing |

## Tests

```sh
swift test --package-path Packages/KeepMeFitCore
```

`keepmefitTests` runs eight weeks of made-up planning and logging on a
simulator (⌘U in Xcode). CI runs all of these on every pull request.

## Entry links

`keepmefit://review`, `plan`, `log?slot=lunch`, `today` and `shopping` open the
matching screen. Reminders use the same screens.

## Recipe import

Tap Import and pick a `.melarecipe` or `.melarecipes` file, add a web link, or
share a page to KeepMeFit. Recipes already in
the library are skipped. Imported tags are suggestions until you review them.

Do not commit real recipe exports: they hold other people's text and photos.
