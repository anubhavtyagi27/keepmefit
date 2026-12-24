import SwiftData
import SwiftUI

@main
struct keepmefitApp: App {
    var body: some Scene {
        WindowGroup {
            LibraryView()
        }
        .modelContainer(for: [RecipeRecord.self, RecipePhoto.self])
    }
}
