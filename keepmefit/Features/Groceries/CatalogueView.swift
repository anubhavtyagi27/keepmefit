import KeepMeFitCore
import SwiftData
import SwiftUI

/// Preferred brands and packs, each saved from a shop's product link.
struct CatalogueView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \CatalogueItem.key) private var items: [CatalogueItem]
    @Query private var entries: [PlanEntry]
    @Query private var recipes: [RecipeRecord]
    @State private var isAdding = false
    @State private var addingFor: Ingredient?

    private struct Ingredient: Identifiable {
        let id: String
    }

    /// Ingredients of the coming week's cooking with no preferred product yet.
    private var missing: [String] {
        let today = Day(.now).number
        let soon = Set(entries.filter {
            $0.status == .planned && $0.dayNumber >= today && $0.dayNumber < today + 7
        }.map(\.recipeID))
        let needed = recipes.filter { soon.contains($0.id) }
            .reduce(into: Set<String>()) { $0.formUnion(IngredientName.keys(for: $1.ingredients)) }
        return needed.subtracting(IngredientName.staples).subtracting(items.map(\.key)).sorted()
    }

    var body: some View {
        List {
            Button("Add a product link", systemImage: "link.badge.plus") { isAdding = true }
            ForEach(items) { item in
                Link(destination: item.url) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.name)
                        Text([item.key.capitalized, item.packSize, item.store.name]
                            .filter { !$0.isEmpty }.joined(separator: " · "))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .tint(.primary)
                .swipeActions {
                    Button("Delete", role: .destructive) {
                        context.delete(item)
                        context.saveNow()
                    }
                }
            }
            let missing = missing
            if !missing.isEmpty {
                Section {
                    ForEach(missing, id: \.self) { key in
                        Button(key.capitalized, systemImage: "plus") { addingFor = Ingredient(id: key) }
                    }
                } header: {
                    Text("In your plan, no product yet")
                } footer: {
                    Text("Or share a product page to KeepMeFit from a shop app.")
                }
            }
        }
        .sheet(isPresented: $isAdding) { AddProductView() }
        .sheet(item: $addingFor) { AddProductView(ingredient: $0.id) }
    }
}

struct AddProductView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var shared: String
    @State private var name: String
    @State private var ingredient: String
    /// The ingredient filled in from the name, so typing over it is respected.
    @State private var guess = ""
    @State private var packSize = ""
    @Query private var pantry: [PantryItem]
    @Query private var recipes: [RecipeRecord]
    private let onSave: () -> Void

    init(sharedText: String = "", ingredient: String = "", onSave: @escaping () -> Void = {}) {
        _shared = State(initialValue: sharedText)
        _name = State(initialValue: ProductLink(sharedText: sharedText)?.suggestedName ?? "")
        _ingredient = State(initialValue: ingredient)
        self.onSave = onSave
    }

    private var known: Set<String> {
        recipes.reduce(into: Set(pantry.map(\.key))) { $0.formUnion(IngredientName.keys(for: $1.ingredients)) }
    }

    private var suggestions: [String] {
        let typed = ingredient.trimmingCharacters(in: .whitespaces).lowercased()
        guard !typed.isEmpty, !known.contains(typed) else { return [] }
        return Array(known.filter { $0.contains(typed) }.sorted().prefix(4))
    }

    private func guessIngredient() {
        guard ingredient == guess else { return }
        guess = IngredientName.match(product: name, among: known) ?? ""
        ingredient = guess
    }

    private var link: ProductLink? { ProductLink(sharedText: shared) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Paste the product link", text: $shared, axis: .vertical)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    PasteButton(payloadType: String.self) { strings in
                        shared = strings.first ?? ""
                    }
                } footer: {
                    if let link {
                        Text(link.store.name)
                    } else if !shared.isEmpty {
                        Text("No web link found in that text.")
                    }
                }
                Section {
                    TextField("Product name, with brand", text: $name)
                    TextField("Ingredient it is, such as milk", text: $ingredient)
                        .textInputAutocapitalization(.never)
                    ForEach(suggestions, id: \.self) { key in
                        Button(key.capitalized) { ingredient = key }
                    }
                    TextField("Pack size", text: $packSize)
                } footer: {
                    if link == nil || name.trimmingCharacters(in: .whitespaces).isEmpty
                        || GroceryStore.key(for: ingredient) == nil {
                        Text("To save, add the product link, its name and the ingredient it is.")
                    }
                }
            }
            .navigationTitle("Add product")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(link == nil || name.trimmingCharacters(in: .whitespaces).isEmpty
                                  || GroceryStore.key(for: ingredient) == nil)
                }
            }
            .onChange(of: shared) {
                if name.isEmpty, let link { name = link.suggestedName }
            }
            .onChange(of: name) { guessIngredient() }
            .onAppear { guessIngredient() }
        }
    }

    private func save() {
        guard let link, let key = GroceryStore.key(for: ingredient) else { return }
        context.insert(CatalogueItem(key: key, name: name.trimmingCharacters(in: .whitespaces),
                                     packSize: packSize, link: link))
        context.saveNow()
        onSave()
        dismiss()
    }
}
