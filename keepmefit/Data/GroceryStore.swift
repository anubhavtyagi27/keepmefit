import Foundation
import KeepMeFitCore
import SwiftData

/// Changes to the pantry and shopping list.
struct GroceryStore {
    let context: ModelContext
    var now: Date = .now

    /// The ingredient name for something typed by hand.
    static func key(for text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return trimmed.isEmpty ? nil : IngredientName.key(for: trimmed) ?? trimmed
    }

    /// Ingredients of a recipe that are neither in the pantry, the catalogue nor
    /// on the list, so the app has not been told anything about them.
    func unknownIngredients(in lines: [RecipeLine]) -> [String] {
        let known = Set(context.all(PantryItem.self).map(\.key))
            .union(context.all(CatalogueItem.self).map(\.key))
            .union(context.all(ShoppingExtra.self).map(\.key))
        return IngredientName.keys(for: lines).subtracting(IngredientName.staples).subtracting(known).sorted()
    }

    func set(_ key: String, to level: StockLevel) {
        item(key).level = level
        context.saveNow()
    }

    func markBought(_ key: String) {
        let item = item(key)
        item.level = .have
        let today = Day(now).number
        if !item.boughtDays.contains(today) {
            item.boughtDays.append(today)
        }
        for extra in context.all(ShoppingExtra.self) where extra.key == key {
            context.delete(extra)
        }
        context.saveNow()
    }

    func addToList(_ key: String) {
        if !context.all(ShoppingExtra.self).contains(where: { $0.key == key }) {
            context.insert(ShoppingExtra(key: key))
            context.saveNow()
        }
    }

    /// Notes that cooking a meal used what is in the pantry, which is how reorder
    /// hints learn. Leftovers use nothing new.
    func recordUse(of meal: MealLog, undo: Bool = false) {
        guard !meal.isLeftover, let id = meal.recipeID,
              let recipe = context.all(RecipeRecord.self).first(where: { $0.id == id }) else { return }
        let keys = IngredientName.keys(for: recipe.ingredients)
        for item in context.all(PantryItem.self) where keys.contains(item.key) {
            if !undo {
                item.usedDays.append(meal.dayNumber)
            } else if let index = item.usedDays.lastIndex(of: meal.dayNumber) {
                item.usedDays.remove(at: index)
            }
        }
    }

    private func item(_ key: String) -> PantryItem {
        if let existing = context.all(PantryItem.self).first(where: { $0.key == key }) {
            return existing
        }
        let item = PantryItem(key: key)
        context.insert(item)
        return item
    }
}
