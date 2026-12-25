import KeepMeFitCore
import SwiftData
import SwiftUI

/// Built from the coming week's plan, what is running out and what was added by hand.
struct ShoppingListView: View {
    @Environment(\.modelContext) private var context
    @Query private var entries: [PlanEntry]
    @Query private var recipes: [RecipeRecord]
    @Query private var pantry: [PantryItem]
    @Query private var extras: [ShoppingExtra]
    @Query(sort: \CatalogueItem.addedAt, order: .reverse) private var catalogue: [CatalogueItem]
    @State private var newItem = ""
    @State private var isConfirmingAll = false

    private var store: GroceryStore { GroceryStore(context: context) }

    private var needs: [ShoppingNeed] {
        let today = Day(.now)
        let byID = Dictionary(recipes.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let planned = entries.filter {
            $0.status == .planned && !$0.isLeftover
                && $0.dayNumber >= today.number && $0.dayNumber < today.number + 7
        }.compactMap { entry in
            byID[entry.recipeID].map {
                (recipe: $0.title, keys: IngredientName.keys(for: $0.ingredients))
            }
        }
        return ShoppingList.needs(planned: planned, pantry: pantry.map(\.state), today: today)
    }

    var body: some View {
        let needs = needs
        let added = Set(extras.map(\.key)).subtracting(needs.map(\.key)).sorted()
        List {
            Section {
                TextField("Add an item", text: $newItem)
                    .submitLabel(.done)
                    .onSubmit {
                        if let key = GroceryStore.key(for: newItem) { store.addToList(key) }
                        newItem = ""
                    }
            }
            if needs.isEmpty && added.isEmpty {
                Text("Nothing to buy. Plan a week and the ingredients you lack appear here.")
                    .foregroundStyle(.secondary)
            }
            ForEach(added, id: \.self) { key in
                row(key, why: "Added by you")
            }
            ForEach(needs, id: \.key) { need in
                row(need.key, why: why(need))
            }
        }
        .confirmationDialog("Mark everything on the list as bought?", isPresented: $isConfirmingAll,
                            titleVisibility: .visible) {
            Button("Mark all bought") { (added + needs.map(\.key)).forEach(store.markBought) }
        }
        .toolbar {
            if !needs.isEmpty || !added.isEmpty {
                ShareLink(item: (added + needs.map(\.key)).map { "- \($0)" }.joined(separator: "\n"))
                Button("Bought everything", systemImage: "checklist.checked") { isConfirmingAll = true }
            }
        }
    }

    private func row(_ key: String, why: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Button("Mark \(key) as bought", systemImage: "circle") { store.markBought(key) }
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
            VStack(alignment: .leading, spacing: 4) {
                Text(key.capitalized)
                Text(why)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                if let item = catalogue.first(where: { $0.key == key }) {
                    Link("\(item.name) · \(item.store.name)", destination: item.url)
                        .font(.caption)
                        .buttonStyle(.borderless)
                }
            }
        }
        .swipeActions {
            Button("Have it") { store.set(key, to: .have); removeExtra(key) }
        }
    }

    private func removeExtra(_ key: String) {
        extras.filter { $0.key == key }.forEach(context.delete)
        context.saveNow()
    }

    private func why(_ need: ShoppingNeed) -> String {
        var parts: [String] = []
        switch need.reason {
        case .markedOut?: parts.append("You are out")
        case .markedLow?: parts.append("Running low")
        case .usuallyUsedUp(let meals)?: parts.append("Usually used up after \(meals) meals")
        case .pastShelfLife(let days)?: parts.append("Bought \(days) days ago")
        case nil: break
        }
        if !need.recipes.isEmpty { parts.append("For " + need.recipes.joined(separator: ", ")) }
        return parts.joined(separator: " · ")
    }
}
