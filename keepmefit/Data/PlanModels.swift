import Foundation
import KeepMeFitCore
import SwiftData

enum PlanStatus: String {
    case planned, eaten, skipped
    /// Something else was eaten instead.
    case replaced
    /// Changed before the meal. Kept only so the planner learns from it.
    case swappedOut
}

/// A recipe placed in a slot of the week.
@Model
final class PlanEntry {
    @Attribute(.unique) var id: UUID
    var dayNumber: Int
    var slotRaw: String
    var recipeID: UUID
    var isLocked: Bool
    var isLeftover: Bool
    var statusRaw: String

    init(day: Day, slot: MealSlot, recipeID: UUID, isLocked: Bool = false, isLeftover: Bool = false) {
        id = UUID()
        dayNumber = day.number
        slotRaw = slot.rawValue
        self.recipeID = recipeID
        self.isLocked = isLocked
        self.isLeftover = isLeftover
        statusRaw = PlanStatus.planned.rawValue
    }

    var day: Day { Day(number: dayNumber) }
    var slot: MealSlot { MealSlot(rawValue: slotRaw) ?? .dinner }
    var status: PlanStatus {
        get { PlanStatus(rawValue: statusRaw) ?? .planned }
        set { statusRaw = newValue.rawValue }
    }
}

/// Something that was eaten. Values are copied from the recipe, so later edits
/// or deletion of the recipe do not rewrite history.
@Model
final class MealLog {
    @Attribute(.unique) var id: UUID
    var dayNumber: Int
    var slotRaw: String
    var recipeID: UUID?
    var title: String
    var portions: Double
    var isLeftover: Bool
    var planEntryID: UUID?
    var proteinRaw: String?
    var calories: Double?
    var protein: Double?
    var carbs: Double?
    var fat: Double?
    var loggedAt: Date

    init(day: Day, slot: MealSlot, title: String, portions: Double, recipe: RecipeRecord? = nil,
         planEntry: PlanEntry? = nil) {
        id = UUID()
        dayNumber = day.number
        slotRaw = slot.rawValue
        recipeID = recipe?.id
        self.title = title
        self.portions = portions
        isLeftover = planEntry?.isLeftover ?? false
        planEntryID = planEntry?.id
        proteinRaw = recipe?.mainProteinRaw
        calories = recipe?.calories
        protein = recipe?.protein
        carbs = recipe?.carbs
        fat = recipe?.fat
        loggedAt = .now
    }

    var day: Day { Day(number: dayNumber) }
    var slot: MealSlot { MealSlot(rawValue: slotRaw) ?? .dinner }
    var mainProtein: MainProtein? { proteinRaw.flatMap(MainProtein.init(rawValue:)) }
    var nutrition: Nutrition { Nutrition(calories: calories, protein: protein, carbs: carbs, fat: fat) }
}
