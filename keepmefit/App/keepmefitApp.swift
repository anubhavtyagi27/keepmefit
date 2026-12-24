import SwiftData
import SwiftUI

@main
struct keepmefitApp: App {
    @State private var cloud = CloudSync()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(cloud)
        }
        .modelContainer(for: [
            RecipeRecord.self, RecipePhoto.self, PlanEntry.self, MealLog.self,
            PantryItem.self, CatalogueItem.self, ShoppingExtra.self
        ])
    }
}
