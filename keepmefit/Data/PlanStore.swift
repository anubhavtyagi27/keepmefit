import Foundation
import KeepMeFitCore
import SwiftData

/// Changes to the week's plan and to what was eaten.
struct PlanStore {
    let context: ModelContext
    /// The current time, replaceable so weeks of use can be simulated in tests.
    var now: Date = .now

    private var today: Day { Day(now) }
    private var groceries: GroceryStore { GroceryStore(context: context, now: now) }

    private func isOver(_ day: Day, _ slot: MealSlot) -> Bool {
        slot.isOver(on: day, today: today, hour: Calendar.current.component(.hour, from: now))
    }

    // MARK: Planning

    /// Fills empty slots from now on. Past meals are never invented.
    func fill(_ days: [Day]) {
        fillEmpty(days.flatMap { day in MealSlot.inDayOrder.map { SlotKey(day, $0) } })
    }

    /// Fills those of the given slots that have no meal yet.
    private func fillEmpty(_ slots: [SlotKey]) {
        let taken = Set(activeEntries().map { SlotKey($0.day, $0.slot) })
            .union(context.all(MealLog.self).map { SlotKey($0.day, $0.slot) })
        let empty = slots.filter { !taken.contains($0) && !isOver($0.day, $0.slot) }

        for meal in planner().fill(empty, seed: UInt64.random(in: 0...UInt64.max)) {
            context.insert(PlanEntry(day: meal.day, slot: meal.slot, recipeID: meal.recipeID,
                                     isLeftover: meal.isLeftover))
        }
        context.saveNow()
    }

    /// Chooses again for every slot that is not locked or already over.
    func replan(_ days: [Day]) {
        for entry in activeEntries() where entry.status == .planned && !entry.isLocked
            && days.contains(entry.day) && !isOver(entry.day, entry.slot) {
            // A Sunday dinner's leftovers sit in the next week.
            removeLeftovers(of: entry)
            context.delete(entry)
        }
        context.saveNow()
        fill(days)
    }

    /// Puts a chosen recipe in a slot. It is locked so that re-planning keeps it.
    func assign(_ recipe: RecipeRecord, day: Day, slot: MealSlot) {
        for entry in activeEntries() where entry.day == day && entry.slot == slot && entry.status == .planned {
            if entry.recipeID == recipe.id {
                entry.isLocked = true
                context.saveNow()
                return
            }
            entry.status = .swappedOut
            removeLeftovers(of: entry)
        }
        context.insert(PlanEntry(day: day, slot: slot, recipeID: recipe.id, isLocked: true))
        context.saveNow()
        if slot == .dinner { addLeftovers(after: day) }
    }

    /// Fills the next lunch from this dinner, if it is free and there is enough.
    private func addLeftovers(after day: Day) {
        let lunch = SlotKey(day.advanced(by: 1), .lunch)
        let planner = planner()
        guard planner.settings.slots.contains(.lunch),
              !activeEntries().contains(where: { $0.day == lunch.day && $0.slot == .lunch }),
              !context.all(MealLog.self).contains(where: { $0.day == lunch.day && $0.slot == .lunch }),
              !isOver(lunch.day, .lunch),
              let meal = planner.fill([lunch]).first, meal.isLeftover else { return }
        context.insert(PlanEntry(day: meal.day, slot: meal.slot, recipeID: meal.recipeID, isLeftover: true))
        context.saveNow()
    }

    func toggleLock(_ entry: PlanEntry) {
        entry.isLocked.toggle()
        context.saveNow()
    }

    func clear(_ entry: PlanEntry) {
        removeLeftovers(of: entry)
        context.delete(entry)
        context.saveNow()
    }

    /// Recipes for a slot, best suggestion first.
    func suggestions(day: Day, slot: MealSlot) -> [UUID] {
        planner().ranked(for: SlotKey(day, slot)).map(\.id)
    }

    // MARK: Logging

    func confirmEaten(_ entry: PlanEntry) {
        guard entry.status == .planned, let recipe = recipe(entry.recipeID) else { return }
        entry.status = .eaten
        record(MealLog(day: entry.day, slot: entry.slot, title: recipe.title,
                       portions: Double(Preferences.planner.servingsPerMeal),
                       recipe: recipe, planEntry: entry))
    }

    /// Confirms every planned meal of these days that has not been answered.
    func confirmAll(_ entries: [PlanEntry]) {
        entries.sorted { ($0.dayNumber, $0.slot.order) < ($1.dayNumber, $1.slot.order) }
            .forEach(confirmEaten)
    }

    /// The planned meal did not happen. Leftovers that depended on it are re-planned.
    func skip(_ entry: PlanEntry) {
        entry.status = .skipped
        let freed = removeLeftovers(of: entry)
        context.saveNow()
        fillEmpty(freed)
    }

    /// Logs a meal that was not the planned one, or was not planned at all.
    func log(day: Day, slot: MealSlot, recipe: RecipeRecord?, title: String, portions: Double) {
        var freed: [SlotKey] = []
        var fulfilled: PlanEntry?
        for entry in activeEntries() where entry.day == day && entry.slot == slot && entry.status == .planned {
            // Logging what was planned is a confirmation, however it was entered.
            if entry.recipeID == recipe?.id {
                entry.status = .eaten
                fulfilled = entry
            } else {
                entry.status = .replaced
                freed += removeLeftovers(of: entry)
            }
        }
        record(MealLog(day: day, slot: slot, title: recipe?.title ?? title,
                       portions: portions, recipe: recipe, planEntry: fulfilled))
        fillEmpty(freed)
        if slot == .dinner { addLeftovers(after: day) }
    }

    /// Undoes a log. A planned meal goes back to waiting for review.
    func delete(_ meal: MealLog) {
        let othersRemain = context.all(MealLog.self).contains {
            $0.id != meal.id && $0.day == meal.day && $0.slot == meal.slot
        }
        let replaced = activeEntries().filter { entry in
            entry.id == meal.planEntryID
                || (!othersRemain && entry.status == .replaced
                    && entry.day == meal.day && entry.slot == meal.slot)
        }
        replaced.forEach { $0.status = .planned }
        groceries.recordUse(of: meal, undo: true)
        HealthLogger.remove(mealID: meal.id)
        context.delete(meal)
        context.saveNow()
    }

    /// Drops a deleted recipe from meals still to come.
    func forget(recipeID: UUID) {
        for entry in context.all(PlanEntry.self) where entry.recipeID == recipeID && entry.status == .planned {
            context.delete(entry)
        }
    }

    // MARK: Helpers

    private func record(_ meal: MealLog) {
        context.insert(meal)
        groceries.recordUse(of: meal)
        HealthLogger.add(meal)
        context.saveNow()
    }

    @discardableResult
    private func removeLeftovers(of source: PlanEntry) -> [SlotKey] {
        guard !source.isLeftover else { return [] }
        let next = source.day.advanced(by: 1)
        let leftovers = activeEntries().filter {
            $0.isLeftover && $0.status == .planned && !$0.isLocked
                && $0.day == next && $0.recipeID == source.recipeID
        }
        let freed = leftovers.map { SlotKey($0.day, $0.slot) }
        leftovers.forEach(context.delete)
        return freed
    }

    private func activeEntries() -> [PlanEntry] {
        context.all(PlanEntry.self).filter { $0.status != .swappedOut && !$0.isDeleted }
    }

    private func recipe(_ id: UUID) -> RecipeRecord? {
        context.all(RecipeRecord.self).first { $0.id == id }
    }

    private func planner() -> Planner {
        let candidates = context.all(RecipeRecord.self).map { recipe in
            PlanCandidate(
                id: recipe.id, tags: recipe.tags,
                minutes: recipe.totalMinutes ?? recipe.cookMinutes, servings: recipe.servings,
                ingredientKeys: IngredientName.keys(for: recipe.ingredients)
                    .subtracting(IngredientName.staples),
                isFavorite: recipe.isFavorite
            )
        }
        // What was eaten counts as much as what is still planned.
        let logged = context.all(MealLog.self).compactMap { meal in
            meal.recipeID.map { PlannedMeal(day: meal.day, slot: meal.slot, recipeID: $0) }
        }
        let planned = activeEntries().filter { $0.status == .planned }.map {
            PlannedMeal(day: $0.day, slot: $0.slot, recipeID: $0.recipeID, isLeftover: $0.isLeftover)
        }
        var rejections: [UUID: Int] = [:]
        for entry in context.all(PlanEntry.self)
        where [.swappedOut, .skipped, .replaced].contains(entry.status) {
            rejections[entry.recipeID, default: 0] += 1
        }
        let pantry = context.all(PantryItem.self).map(\.state)
            .filter { Reorder.isAtHome($0, today: today) }.map(\.key)
        return Planner(candidates: candidates, settings: Preferences.planner, context: logged + planned,
                       pantry: Set(pantry), rejections: rejections)
    }
}
