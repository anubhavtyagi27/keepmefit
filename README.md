# KeepMeFit

A meal companion for iOS. It keeps your recipes, plans the week's cooking and
logs meals from that plan.

The recipe library, weekly planner, meal logging, pantry, shopping list and
product catalogue are in place. Store carts, sync and publishing come later.

## Requirements

- Xcode 26 or later
- iOS 26 or later

Open `keepmefit.xcodeproj`, choose a simulator or device and press ⌘R.

## Layout

| Path | Contents |
| --- | --- |
| `keepmefit/` | The SwiftUI app: SwiftData storage, screens and Apple Health |
| `Packages/KeepMeFitCore/` | Recipe model, Mela import, planner and grocery logic, with tests |

## Tests

```sh
swift test --package-path Packages/KeepMeFitCore
```

CI runs these tests and builds the app on every pull request.

## Recipe import

Tap Import and pick a `.melarecipe` or `.melarecipes` file. Recipes already in
the library are skipped. Imported tags are suggestions until you review them.

Do not commit real recipe exports: they hold other people's text and photos.
