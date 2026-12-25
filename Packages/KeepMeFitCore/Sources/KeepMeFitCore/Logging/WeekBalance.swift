/// A plain summary of what was eaten, with no targets.
public struct WeekBalance: Equatable, Sendable {
    public var meals = 0
    public var proteins: [MainProtein: Int] = [:]
    /// Meals that had published nutrition, which the averages are based on.
    public var measuredMeals = 0
    public var averageCalories: Double?
    public var averageProtein: Double?

    public init(meals: [(protein: MainProtein?, portions: Double, nutrition: Nutrition)]) {
        self.meals = meals.count
        for meal in meals {
            if let protein = meal.protein, protein != .none {
                proteins[protein, default: 0] += 1
            }
        }
        measuredMeals = meals.count { !$0.nutrition.isEmpty }
        averageCalories = Self.average(meals.compactMap { meal in meal.nutrition.calories.map { $0 * meal.portions } })
        averageProtein = Self.average(meals.compactMap { meal in meal.nutrition.protein.map { $0 * meal.portions } })
    }

    private static func average(_ values: [Double]) -> Double? {
        values.isEmpty ? nil : values.reduce(0, +) / Double(values.count)
    }
}
