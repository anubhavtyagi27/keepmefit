import SwiftData
import SwiftUI

@main
struct keepmefitApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(for: [
            RecipeRecord.self, RecipePhoto.self, PlanEntry.self, MealLog.self,
            PantryItem.self, CatalogueItem.self, ShoppingExtra.self
        ])
    }
}
