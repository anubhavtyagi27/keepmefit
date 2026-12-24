import SwiftUI

struct RootView: View {
    var body: some View {
        TabView {
            Tab("Today", systemImage: "sun.max") { TodayView() }
            Tab("Week", systemImage: "calendar") { WeekView() }
            Tab("Recipes", systemImage: "book") { LibraryView() }
            Tab("Groceries", systemImage: "basket") { GroceriesView() }
        }
    }
}
