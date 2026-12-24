# KeepMeFit

A meal companion for iOS. It keeps your recipes, plans the week's cooking and
logs meals from that plan.

The first phase, the recipe library, is in place. Planning, logging and the
grocery catalogue come next.

## Requirements

- Xcode 26 or later
- iOS 26 or later

Open `keepmefit.xcodeproj`, choose a simulator or device and press ⌘R.

## Layout

| Path | Contents |
| --- | --- |
| `keepmefit/` | The SwiftUI app: SwiftData storage and screens |
| `Packages/KeepMeFitCore/` | Recipe model, Mela import and tag suggestions, with tests |

## Tests

```sh
swift test --package-path Packages/KeepMeFitCore
```

CI runs these tests and builds the app on every pull request.

## Recipe import

Tap Import and pick a `.melarecipe` or `.melarecipes` file. Recipes already in
the library are skipped. Imported tags are suggestions until you review them.

Do not commit real recipe exports: they hold other people's text and photos.
