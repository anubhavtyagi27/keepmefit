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
        .modelContainer(Self.container)
    }

    /// The database stays in the app's own folder. With an app group, SwiftData
    /// would otherwise move to the shared one, which the share extension does not
    /// need, and could leave existing data behind.
    private static let container: ModelContainer = {
        let schema = Schema([
            RecipeRecord.self, RecipePhoto.self, PlanEntry.self, MealLog.self,
            PantryItem.self, CatalogueItem.self, ShoppingExtra.self
        ])
        do {
            return try ModelContainer(
                for: schema, configurations: ModelConfiguration(schema: schema, groupContainer: .none))
        } catch {
            // There is nothing useful to show without the database.
            fatalError("Could not open the database: \(error)")
        }
    }()
}
