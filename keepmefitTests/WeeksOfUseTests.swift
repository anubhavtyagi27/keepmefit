import Foundation
import KeepMeFitCore
import SwiftData
import Testing
@testable import keepmefit

/// Drives the real planning and logging code through weeks of made-up use and
/// checks that the data still makes sense at the end of every day.
@MainActor
@Suite(.serialized)
struct WeeksOfUseTests {
    /// Repeatable randomness, so a failure can be run again.
    private struct Dice: RandomNumberGenerator {
        var state: UInt64
        mutating func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var value = state
            value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
            value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
            return value ^ (value >> 31)
        }
    }

    private func makeContainer() throws -> ModelContainer {
        let schema = Schema([
            RecipeRecord.self, RecipePhoto.self, PlanEntry.self, MealLog.self,
            PantryItem.self, CatalogueItem.self, ShoppingExtra.self
        ])
        return try ModelContainer(
            for: schema, configurations: ModelConfiguration(schema: schema, isStoredInMemoryOnly: true,
                                                            groupContainer: .none))
    }

    private func addRecipes(to context: ModelContext) {
        let proteins: [MainProtein] = [.chicken, .paneer, .legumes, .egg, .fish, .none]
        let ingredients = ["onion", "tomato", "rice", "paneer", "chicken", "dal", "spinach", "egg", "milk", "potato"]
        for index in 0 ..< 36 {
            var draft = RecipeDraft(title: "Dish \(index)")
            let protein = proteins[index % proteins.count]
            draft.tags = RecipeTags(
                mealSlots: index % 3 == 0 ? [.breakfast] : [.lunch, .dinner],
                diet: protein == .chicken || protein == .fish ? .nonVegetarian : protein == .egg ? .egg : .vegetarian,
                mainProtein: protein)
            draft.servings = index % 4 == 1 ? 4 : 1
            draft.totalMinutes = 20 + index % 5 * 10
            draft.ingredients = [ingredients[index % 10], ingredients[(index + 3) % 10]].map { RecipeLine("1 cup \($0)") }
            draft.nutrition.calories = 300 + Double(index)
            RecipeStore(context: context).insert(draft)
        }
    }

    private func check(_ context: ModelContext, on day: Day) {
        let planned = context.all(PlanEntry.self).filter { $0.status == .planned }
        let logs = context.all(MealLog.self)
        let plannedSlots = planned.map { SlotKey($0.day, $0.slot) }
        let loggedSlots = Set(logs.map { SlotKey($0.day, $0.slot) })
        #expect(Set(plannedSlots).count == plannedSlots.count, "two plans in one slot on day \(day.number)")
        #expect(loggedSlots.isDisjoint(with: plannedSlots), "a logged slot is still planned on day \(day.number)")

        for leftover in planned where leftover.isLeftover && !leftover.isLocked {
            let before = leftover.day.advanced(by: -1)
            let cooked = planned.contains { $0.day == before && $0.slot == .dinner && $0.recipeID == leftover.recipeID }
                || logs.contains { $0.day == before && $0.slot == .dinner && $0.recipeID == leftover.recipeID }
            #expect(cooked, "leftovers without the dinner on day \(leftover.dayNumber)")
        }
        let recipes = Set(context.all(RecipeRecord.self).map(\.id))
        #expect(planned.allSatisfy { recipes.contains($0.recipeID) })
        #expect(context.all(PantryItem.self).allSatisfy { $0.usedDays.count <= logs.count })
    }

    @Test(arguments: [1, 2, 3] as [UInt64])
    func eightWeeks(seed: UInt64) throws {
        let saved = UserDefaults.standard.data(forKey: Preferences.plannerKey)
        defer { UserDefaults.standard.set(saved, forKey: Preferences.plannerKey) }
        UserDefaults.standard.set(Preferences.data(for: PlannerSettings()), forKey: Preferences.plannerKey)

        // A context does not keep its container alive, so hold it for the whole test.
        let container = try makeContainer()
        let context = container.mainContext
        defer { withExtendedLifetime(container) {} }
        addRecipes(to: context)
        var dice = Dice(state: seed)
        let monday = Day(Date()).week[0]
        var longestList = 0

        for offset in 0 ..< 56 {
            let day = monday.advanced(by: offset)
            let morning = Calendar.current.date(bySettingHour: 7, minute: 0, second: 0, of: day.date())!
            let night = Calendar.current.date(bySettingHour: 22, minute: 0, second: 0, of: day.date())!
            var store = PlanStore(context: context, now: morning)

            if offset % 7 == 0 {
                store.fill(day.week)
                let empty = day.week.count * 3 - context.all(PlanEntry.self)
                    .filter { $0.status == .planned && day.week.contains($0.day) }.count
                    - context.all(MealLog.self).filter { day.week.contains($0.day) }.count
                #expect(empty <= 0, "slots left empty in week of day \(day.number)")

                // Shop for the week.
                let shop = GroceryStore(context: context, now: morning)
                let titles = Dictionary(context.all(RecipeRecord.self).map { ($0.id, $0) },
                                        uniquingKeysWith: { first, _ in first })
                let needs = ShoppingList.needs(
                    planned: context.all(PlanEntry.self)
                        .filter { $0.status == .planned && !$0.isLeftover && day.week.contains($0.day) }
                        .compactMap { entry in
                            titles[entry.recipeID].map {
                                (recipe: $0.title, keys: IngredientName.keys(for: $0.ingredients))
                            }
                        },
                    pantry: context.all(PantryItem.self).map(\.state), today: day)
                longestList = max(longestList, needs.count)
                needs.forEach { shop.markBought($0.key) }
            }

            // During the day: change a coming dinner, clear a meal or re-plan.
            let recipes = context.all(RecipeRecord.self).sorted { $0.title < $1.title }
            if Int.random(in: 0 ..< 4, using: &dice) == 0 {
                let dinner = recipes.filter { $0.tags.mealSlots.contains(.dinner) }.randomElement(using: &dice)!
                store.assign(dinner, day: day.advanced(by: Int.random(in: 0 ... 3, using: &dice)), slot: .dinner)
            }
            if Int.random(in: 0 ..< 8, using: &dice) == 0,
               let entry = context.all(PlanEntry.self)
                   .filter({ $0.status == .planned && $0.day >= day })
                   .sorted(by: { ($0.dayNumber, $0.slotRaw) < ($1.dayNumber, $1.slotRaw) })
                   .randomElement(using: &dice) {
                store.clear(entry)
            }
            if offset % 7 == 2 { store.replan(day.week) }
            check(context, on: day)

            // At night: answer most of today's meals, sometimes wrongly at first.
            store = PlanStore(context: context, now: night)
            let todays = context.all(PlanEntry.self).filter { $0.status == .planned && $0.day == day }
                .sorted { $0.slot.order < $1.slot.order }
            for entry in todays where entry.status == .planned && !entry.isDeleted {
                switch Int.random(in: 0 ..< 10, using: &dice) {
                case 0 ..< 5:
                    store.confirmEaten(entry)
                case 5:
                    store.skip(entry)
                case 6:
                    store.log(day: day, slot: entry.slot, recipe: nil, title: "Ate out", portions: 1)
                case 7:
                    // Logging the planned recipe by hand counts as eating it.
                    let recipe = recipes.first { $0.id == entry.recipeID }
                    store.log(day: day, slot: entry.slot, recipe: recipe, title: "", portions: 1)
                    #expect(entry.status == .eaten)
                case 8:
                    store.confirmEaten(entry)
                    if let meal = context.all(MealLog.self).first(where: { $0.planEntryID == entry.id }) {
                        store.delete(meal)
                        #expect(entry.status == .planned)
                        store.confirmEaten(entry)
                    }
                default:
                    break  // Left unanswered.
                }
            }
            check(context, on: day)
        }

        let logs = context.all(MealLog.self)
        #expect(logs.count > 100)
        #expect(longestList <= 10, "the shopping list should not keep growing")
        // With a library this size, the same dish is rarely cooked two days running.
        let cooked = logs.filter { !$0.isLeftover && $0.recipeID != nil }
        let backToBack = cooked.filter { meal in
            cooked.contains { $0.recipeID == meal.recipeID && $0.dayNumber == meal.dayNumber - 1 }
        }
        print("seed \(seed): \(logs.count) meals, \(backToBack.count) cooked two days running, list up to \(longestList)")
        #expect(backToBack.count < cooked.count / 10)
    }
}
