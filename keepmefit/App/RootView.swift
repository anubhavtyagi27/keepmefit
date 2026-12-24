import KeepMeFitCore
import SwiftData
import SwiftUI

struct RootView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(CloudSync.self) private var cloud
    @AppStorage("hasOnboarded") private var hasOnboarded = false

    @State private var sharedProduct: SharedText?
    @State private var savedRecipe: String?
    @State private var isHandlingShares = false

    private struct SharedText: Identifiable {
        let id: String
    }

    var body: some View {
        TabView {
            Tab("Today", systemImage: "sun.max") { TodayView() }
            Tab("Week", systemImage: "calendar") { WeekView() }
            Tab("Recipes", systemImage: "book") { LibraryView() }
            Tab("Groceries", systemImage: "basket") { GroceriesView() }
        }
        .fullScreenCover(isPresented: Binding(get: { !hasOnboarded }, set: { hasOnboarded = !$0 })) {
            OnboardingView { hasOnboarded = true }
        }
        .sheet(item: $sharedProduct, onDismiss: { Task { await handleShares() } }) { shared in
            // Closing the sheet, saved or not, deals with the item.
            AddProductView(sharedText: shared.id)
                .onDisappear { ShareInbox.remove(shared.id) }
        }
        .alert("Recipe saved", isPresented: Binding(
            get: { savedRecipe != nil }, set: { if !$0 { savedRecipe = nil } }
        )) {} message: {
            Text("\(savedRecipe ?? "") is in your recipes. Check its details and tags.")
        }
        .task {
            await handleShares()
            await cloud.sync(context)
        }
        .onChange(of: scenePhase) {
            Task {
                if scenePhase == .active { await handleShares() }
                if scenePhase != .inactive { await cloud.sync(context) }
            }
        }
    }

    /// Shop links open the catalogue form; anything else is taken as a recipe.
    private func handleShares() async {
        guard !isHandlingShares, sharedProduct == nil else { return }
        isHandlingShares = true
        defer { isHandlingShares = false }
        for item in ShareInbox.items {
            guard let link = ProductLink(sharedText: item) else {
                ShareInbox.remove(item)
                continue
            }
            if link.store != .other {
                sharedProduct = SharedText(id: item)
                return
            }
            savedRecipe = await RecipeStore(context: context).importWeb(link.url)
            ShareInbox.remove(item)
        }
    }
}
