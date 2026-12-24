import KeepMeFitCore
import SwiftData
import SwiftUI

struct RootView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(CloudSync.self) private var cloud
    @Environment(AppRouter.self) private var router
    @AppStorage("hasOnboarded") private var hasOnboarded = false

    @State private var sharedProduct: SharedText?
    @State private var savedRecipe: RecipeRecord?
    @State private var isHandlingShares = false

    private struct SharedText: Identifiable {
        let id: String
    }

    var body: some View {
        @Bindable var router = router
        TabView(selection: $router.page) {
            Tab("Today", systemImage: "sun.max", value: AppRouter.Page.today) { TodayView() }
            Tab("Week", systemImage: "calendar", value: AppRouter.Page.week) { WeekView() }
            Tab("Recipes", systemImage: "book", value: AppRouter.Page.recipes) { LibraryView() }
            Tab("Groceries", systemImage: "basket", value: AppRouter.Page.groceries) { GroceriesView() }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .sheet(item: $router.screen) { screen in
            switch screen {
            case .review: QuickReviewView()
            case .plan(let offset): WeekView(initialOffset: offset, isPlanning: true)
            case .log(let target): LogMealView(target: target)
            case .newIngredients(let keys, let title):
                NavigationStack { NewIngredientsView(keys: keys, savedTitle: title) { router.screen = nil } }
            }
        }
        .onOpenURL { router.open($0) }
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
        ), presenting: savedRecipe) { recipe in
            let keys = GroceryStore(context: context).unknownIngredients(in: recipe.ingredients)
            if !keys.isEmpty {
                Button("Check new ingredients") { router.screen = .newIngredients(keys, savedTitle: nil) }
            }
            Button("OK", role: .cancel) {}
        } message: { recipe in
            Text("\(recipe.title) is in your recipes. Check its details and tags.")
        }
        .task {
            await handleShares()
            await cloud.sync(context)
            Outside.refresh(context)
        }
        .onChange(of: scenePhase) {
            Task {
                if scenePhase == .active { await handleShares() }
                if scenePhase != .inactive {
                    await cloud.sync(context)
                    Outside.refresh(context)
                }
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
