import Foundation
import KeepMeFitCore
import SwiftData
import WidgetKit

/// Keeps reminders and widgets, which live outside the app, in step with it.
enum Outside {
    static func refresh(_ context: ModelContext, now: Date = .now) {
        Reminders.reschedule(context, now: now)
        writeGlance(context, now: now)
        WidgetCenter.shared.reloadAllTimelines()
    }

    private static func writeGlance(_ context: ModelContext, now: Date) {
        let today = Day(now)
        let recipes = Dictionary(context.all(RecipeRecord.self).map { ($0.id, $0) },
                                 uniquingKeysWith: { first, _ in first })
        let entries = context.all(PlanEntry.self).filter {
            $0.dayNumber >= today.number && $0.dayNumber < today.number + 7
                && ($0.status == .planned || $0.status == .eaten)
        }
        let meals = entries.compactMap { entry in
            recipes[entry.recipeID].map {
                Glance.Meal(id: entry.id, day: entry.dayNumber, slot: entry.slot.name,
                            overHour: entry.slot.overHour, title: $0.title,
                            isLeftover: entry.isLeftover, isEaten: entry.status == .eaten)
            }
        }
        let planned = entries.filter { $0.status == .planned && !$0.isLeftover }.compactMap { entry in
            recipes[entry.recipeID].map { (recipe: $0.title, keys: IngredientName.keys(for: $0.ingredients)) }
        }
        let needs = ShoppingList.needs(planned: planned, pantry: context.all(PantryItem.self).map(\.state),
                                       today: today)
        let toBuy = Set(needs.map(\.key)).union(context.all(ShoppingExtra.self).map(\.key)).sorted()
        Glance(meals: meals, toBuy: toBuy).write()
    }
}
