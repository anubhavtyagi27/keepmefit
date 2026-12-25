import KeepMeFitCore
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct LibraryView: View {
    @Environment(\.modelContext) private var context
    @Environment(AppRouter.self) private var router
    @Query(sort: \RecipeRecord.title) private var recipes: [RecipeRecord]

    @State private var search = ""
    @State private var slot: MealSlot?
    @State private var diet: Diet?
    @State private var favoritesOnly = false

    @State private var isAdding = false
    @State private var isImporting = false
    @State private var isImportRunning = false
    @State private var isReviewing = false
    @State private var isAddingLink = false
    @State private var link = ""
    @State private var message: String?

    private static let melaTypes = ["melarecipe", "melarecipes"].compactMap { UTType(filenameExtension: $0) }

    private var visible: [RecipeRecord] {
        recipes.filter { recipe in
            (slot == nil || recipe.tags.mealSlots.contains(slot!))
                && (diet == nil || recipe.tags.diet == diet)
                && (!favoritesOnly || recipe.isFavorite)
                && (search.isEmpty
                    || recipe.title.localizedStandardContains(search)
                    || recipe.ingredientsText.localizedStandardContains(search))
        }
    }

    /// The filters in use, named, so a short list is never a mystery.
    private var activeFilters: [String] {
        [slot?.name, diet?.name, favoritesOnly ? "Favourites" : nil].compactMap(\.self)
    }

    private var pendingReview: Int {
        recipes.count(where: \.needsTagReview)
    }

    var body: some View {
        NavigationStack {
            List {
                if pendingReview > 0 {
                    Button {
                        isReviewing = true
                    } label: {
                        Label("Review tags for \(pendingReview) recipes", systemImage: "tag")
                    }
                }
                if !activeFilters.isEmpty {
                    LabeledContent {
                        Button("Clear", action: clearFilters)
                            .buttonStyle(.borderless)
                    } label: {
                        Label(activeFilters.joined(separator: " · "),
                              systemImage: "line.3.horizontal.decrease.circle.fill")
                    }
                }
                ForEach(visible) { recipe in
                    NavigationLink(value: recipe) {
                        RecipeRow(recipe: recipe)
                    }
                }
            }
            .overlay { emptyState }
            .navigationTitle("Recipes")
            .navigationDestination(for: RecipeRecord.self) { RecipeDetailView(recipe: $0) }
            .searchable(text: $search, prompt: "Title or ingredient")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { filterMenu }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    if isImportRunning {
                        ProgressView()
                    } else {
                        Button("Import", systemImage: "square.and.arrow.down") { isImporting = true }
                    }
                    Menu("Add", systemImage: "plus") {
                        Button("New recipe", systemImage: "square.and.pencil") { isAdding = true }
                        Button("From a web link", systemImage: "link") { isAddingLink = true }
                    }
                }
            }
            .sheet(isPresented: $isAdding) { RecipeEditorView() }
            .sheet(isPresented: $isReviewing) { TagReviewView() }
            .fileImporter(isPresented: $isImporting, allowedContentTypes: Self.melaTypes) { result in
                switch result {
                case .success(let url): runImport(url)
                case .failure(let error): message = error.localizedDescription
                }
            }
            .alert("Add from a link", isPresented: $isAddingLink) {
                TextField("https://", text: $link)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                Button("Add") { addFromLink() }
                Button("Cancel", role: .cancel) { link = "" }
            }
            .alert("Import", isPresented: Binding(
                get: { message != nil }, set: { if !$0 { message = nil } }
            )) {} message: {
                Text(message ?? "")
            }
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        if recipes.isEmpty {
            ContentUnavailableView {
                Label("No recipes yet", systemImage: "book")
            } description: {
                Text("Add one, or import a Mela export.")
            } actions: {
                Button("Import from Mela") { isImporting = true }
                    .buttonStyle(.borderedProminent)
            }
        } else if visible.isEmpty {
            ContentUnavailableView("No matching recipes", systemImage: "magnifyingglass")
        }
    }

    private var filterMenu: some View {
        Menu("Filter", systemImage: activeFilters.isEmpty
             ? "line.3.horizontal.decrease" : "line.3.horizontal.decrease.circle.fill") {
            Picker("Meal", selection: $slot) {
                Text("Any meal").tag(MealSlot?.none)
                ForEach(MealSlot.allCases, id: \.self) { Text($0.name).tag(MealSlot?.some($0)) }
            }
            Picker("Diet", selection: $diet) {
                Text("Any diet").tag(Diet?.none)
                ForEach(Diet.allCases, id: \.self) { Text($0.name).tag(Diet?.some($0)) }
            }
            Toggle("Favourites only", isOn: $favoritesOnly)
        }
    }

    private func addFromLink() {
        defer { link = "" }
        guard let url = LinkClassifier.webURL(link) else {
            message = "That is not a full web address."
            return
        }
        isImportRunning = true
        Task {
            let recipe = await RecipeStore(context: context).importWeb(url)
            isImportRunning = false
            let keys = GroceryStore(context: context).unknownIngredients(in: recipe.ingredients)
            if keys.isEmpty {
                message = "\(recipe.title) is in your recipes."
            } else {
                router.screen = .newIngredients(keys, savedTitle: recipe.title)
            }
        }
    }

    private func clearFilters() {
        slot = nil
        diet = nil
        favoritesOnly = false
    }

    private func runImport(_ url: URL) {
        isImportRunning = true
        Task {
            defer { isImportRunning = false }
            do {
                message = try await RecipeStore(context: context).importMela(from: url)
            } catch {
                message = error.localizedDescription
            }
        }
    }
}

private struct RecipeRow: View {
    let recipe: RecipeRecord

    var body: some View {
        HStack(spacing: 12) {
            RecipePhotoView(data: recipe.coverPhoto)
                .frame(width: 56, height: 56)
                .clipShape(.rect(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 4) {
                Text(recipe.title)
                    .lineLimit(2)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if recipe.isFavorite {
                Spacer()
                Image(systemName: "heart.fill")
                    .foregroundStyle(.pink)
                    .accessibilityLabel("Favourite")
            }
        }
    }

    private var subtitle: String {
        let tags = recipe.tags
        var parts = MealSlot.allCases.filter(tags.mealSlots.contains).map(\.name)
        if let diet = tags.diet { parts.append(diet.name) }
        return parts.isEmpty ? "Not tagged" : parts.joined(separator: " · ")
    }
}
