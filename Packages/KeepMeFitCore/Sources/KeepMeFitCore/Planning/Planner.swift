import Foundation

/// What the planner knows about a recipe.
public struct PlanCandidate: Equatable, Sendable {
    public var id: UUID
    public var tags: RecipeTags
    public var minutes: Int?
    public var servings: Int?
    public var ingredientKeys: Set<String>
    public var isFavorite: Bool

    public init(id: UUID, tags: RecipeTags, minutes: Int? = nil, servings: Int? = nil,
                ingredientKeys: Set<String> = [], isFavorite: Bool = false) {
        self.id = id
        self.tags = tags
        self.minutes = minutes
        self.servings = servings
        self.ingredientKeys = ingredientKeys
        self.isFavorite = isFavorite
    }
}

public struct PlannerSettings: Codable, Equatable, Sendable {
    public var slots: Set<MealSlot> = [.breakfast, .lunch, .dinner]
    public var diets: Set<Diet> = Set(Diet.allCases)
    /// The longest cooking time on Monday to Friday. `nil` means no limit.
    public var weekdayMinutesLimit: Int?
    public var servingsPerMeal = 1
    public var usesLeftovers = true

    public init() {}

    /// Whether a recipe may ever be offered for a slot. Unreviewed recipes with
    /// no diet are only allowed when nothing is excluded.
    public func allows(_ candidate: PlanCandidate, day: Day, slot: MealSlot) -> Bool {
        guard candidate.tags.mealSlots.contains(slot) else { return false }
        if let diet = candidate.tags.diet {
            guard diets.contains(diet) else { return false }
        } else if diets.count < Diet.allCases.count {
            return false
        }
        if !day.isWeekend, let limit = weekdayMinutesLimit, let minutes = candidate.minutes {
            return minutes <= limit
        }
        return true
    }
}

public struct PlannedMeal: Equatable, Sendable {
    public var day: Day
    public var slot: MealSlot
    public var recipeID: UUID
    public var isLeftover: Bool

    public init(day: Day, slot: MealSlot, recipeID: UUID, isLeftover: Bool = false) {
        self.day = day
        self.slot = slot
        self.recipeID = recipeID
        self.isLeftover = isLeftover
    }
}

public struct SlotKey: Hashable, Sendable {
    public var day: Day
    public var slot: MealSlot

    public init(_ day: Day, _ slot: MealSlot) {
        self.day = day
        self.slot = slot
    }
}

/// Chooses recipes with plain scoring rules, so every pick can be tested and
/// explained. It works offline.
public struct Planner: Sendable {
    public var candidates: [PlanCandidate]
    public var settings: PlannerSettings
    /// Meals already eaten or planned around the days being filled.
    public var context: [PlannedMeal]
    /// Ingredients at home.
    public var pantry: Set<String>
    /// How often each recipe was skipped or swapped out.
    public var rejections: [UUID: Int]

    /// The same recipe is not cooked again within this many days, if it can be helped.
    static let repeatGap = 4

    public init(candidates: [PlanCandidate], settings: PlannerSettings, context: [PlannedMeal] = [],
                pantry: Set<String> = [], rejections: [UUID: Int] = [:]) {
        self.candidates = candidates
        self.settings = settings
        self.context = context
        self.pantry = pantry
        self.rejections = rejections
    }

    /// Fills the given empty slots. A slot with no suitable recipe stays empty.
    /// Different seeds break near-ties differently.
    public func fill(_ empty: [SlotKey], seed: UInt64 = 0) -> [PlannedMeal] {
        let ordered = empty
            .filter { settings.slots.contains($0.slot) }
            .sorted { ($0.day, $0.slot.order) < ($1.day, $1.slot.order) }
        var open = Set(ordered)
        var chosen: [PlannedMeal] = []

        // Dinners already chosen or eaten leave lunch for the next day too.
        let byID = Dictionary(candidates.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        for key in ordered where key.slot == .lunch && settings.usesLeftovers && open.contains(key) {
            let day = key.day.advanced(by: -1)
            guard let dinner = context.first(where: { $0.day == day && $0.slot == .dinner && !$0.isLeftover }),
                  let dish = byID[dinner.recipeID], leavesLunch(dish) else { continue }
            chosen.append(PlannedMeal(day: key.day, slot: .lunch, recipeID: dish.id, isLeftover: true))
            open.remove(key)
        }

        for key in ordered where open.contains(key) {
            guard let best = ranked(for: key, among: context + chosen, seed: seed).first else { continue }
            chosen.append(PlannedMeal(day: key.day, slot: key.slot, recipeID: best.id))
            open.remove(key)

            // A dish that serves more than this meal covers the next lunch.
            let next = SlotKey(key.day.advanced(by: 1), .lunch)
            if settings.usesLeftovers, key.slot == .dinner, open.contains(next), leavesLunch(best) {
                chosen.append(PlannedMeal(day: next.day, slot: .lunch, recipeID: best.id, isLeftover: true))
                open.remove(next)
            }
        }
        return chosen
    }

    /// Whether a dinner of this dish also covers a lunch.
    private func leavesLunch(_ dish: PlanCandidate) -> Bool {
        guard let servings = dish.servings else { return false }
        return servings >= 2 * settings.servingsPerMeal && dish.tags.mealSlots.contains(.lunch)
    }

    /// Suitable recipes for a slot, best first. Used for filling and for swapping.
    public func ranked(for key: SlotKey, among meals: [PlannedMeal]? = nil, seed: UInt64 = 0) -> [PlanCandidate] {
        let meals = (meals ?? context).filter { !($0.day == key.day && $0.slot == key.slot) }
        let byID = Dictionary(candidates.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return candidates
            .filter { settings.allows($0, day: key.day, slot: key.slot) }
            .map { ($0, score($0, for: key, meals: meals, byID: byID) + jitter($0.id, key, seed)) }
            .sorted { $0.1 > $1.1 }
            .map(\.0)
    }

    func score(_ candidate: PlanCandidate, for key: SlotKey, meals: [PlannedMeal],
               byID: [UUID: PlanCandidate]) -> Double {
        var score = 0.0
        for meal in meals {
            let distance = abs(meal.day.number - key.day.number)
            guard distance <= 7 else { continue }
            if meal.recipeID == candidate.id {
                // Close repeats are ruled out in all but the smallest libraries.
                score -= distance < Self.repeatGap ? 100 : 20
            }
            guard let protein = candidate.tags.mainProtein, protein != .none,
                  byID[meal.recipeID]?.tags.mainProtein == protein else { continue }
            switch distance {
            case 0: score -= 8
            case 1: score -= 4
            default: score -= 1
            }
        }
        if !candidate.ingredientKeys.isEmpty {
            let atHome = candidate.ingredientKeys.intersection(pantry).count
            score += 6 * Double(atHome) / Double(candidate.ingredientKeys.count)
        }
        if candidate.isFavorite { score += 3 }
        score -= 2 * Double(min(rejections[candidate.id] ?? 0, 5))
        return score
    }

    /// A small stable offset in 0..<2, so equal recipes rotate between weeks.
    private func jitter(_ id: UUID, _ key: SlotKey, _ seed: UInt64) -> Double {
        var hash: UInt64 = 1_469_598_103_934_665_603
        func mix(_ byte: UInt8) { hash = (hash ^ UInt64(byte)) &* 1_099_511_628_211 }
        withUnsafeBytes(of: id.uuid) { $0.forEach(mix) }
        for value in [UInt64(bitPattern: Int64(key.day.number)), UInt64(key.slot.order), seed] {
            withUnsafeBytes(of: value) { $0.forEach(mix) }
        }
        return Double(hash % 2_000) / 1_000
    }
}
