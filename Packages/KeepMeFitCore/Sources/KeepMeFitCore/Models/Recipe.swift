import Foundation

public enum MealSlot: String, Codable, CaseIterable, Sendable {
    case breakfast, lunch, dinner, snack
}

public enum Diet: String, Codable, CaseIterable, Sendable {
    case vegetarian, egg, nonVegetarian
}

public enum MainProtein: String, Codable, CaseIterable, Sendable {
    case chicken, fish, seafood, redMeat, egg, paneer, soy, legumes, dairy, none
}

/// The facts the weekly planner needs about a recipe.
public struct RecipeTags: Codable, Equatable, Sendable {
    public var mealSlots: Set<MealSlot>
    /// `nil` when there is nothing to judge from, so a person has to say.
    public var diet: Diet?
    public var mainProtein: MainProtein?

    public init(mealSlots: Set<MealSlot> = [], diet: Diet? = nil, mainProtein: MainProtein? = nil) {
        self.mealSlots = mealSlots
        self.diet = diet
        self.mainProtein = mainProtein
    }

    public var isComplete: Bool {
        !mealSlots.isEmpty && diet != nil && mainProtein != nil
    }
}

/// Per-serving values as published with the recipe.
public struct Nutrition: Codable, Equatable, Sendable {
    public var calories: Double?
    public var protein: Double?
    public var carbs: Double?
    public var fat: Double?
    public var fiber: Double?

    public init(calories: Double? = nil, protein: Double? = nil, carbs: Double? = nil,
                fat: Double? = nil, fiber: Double? = nil) {
        self.calories = calories
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
        self.fiber = fiber
    }

    public var isEmpty: Bool {
        calories == nil && protein == nil && carbs == nil && fat == nil && fiber == nil
    }
}

/// One line of an ingredient list or method. Headings group the lines below them.
public struct RecipeLine: Codable, Equatable, Sendable {
    public var text: String
    public var isHeading: Bool

    public init(_ text: String, isHeading: Bool = false) {
        self.text = text
        self.isHeading = isHeading
    }

    /// Splits free text into lines. A leading `#` or a trailing `:` marks a heading.
    public static func parse(_ text: String) -> [RecipeLine] {
        text.split(whereSeparator: \.isNewline).compactMap { raw in
            var line = raw.trimmingCharacters(in: .whitespaces)
            var isHeading = false
            if line.hasPrefix("#") {
                line = String(line.drop(while: { $0 == "#" })).trimmingCharacters(in: .whitespaces)
                isHeading = true
            } else if line.hasSuffix(":") {
                line = String(line.dropLast())
                isHeading = true
            }
            return line.isEmpty ? nil : RecipeLine(line, isHeading: isHeading)
        }
    }

    /// The inverse of `parse`, used by the editor.
    public static func text(from lines: [RecipeLine]) -> String {
        lines.map { $0.isHeading ? "# \($0.text)" : $0.text }.joined(separator: "\n")
    }
}

/// A recipe as a plain value, independent of how it is stored.
public struct RecipeDraft: Equatable, Sendable {
    public var title: String
    public var summary: String = ""
    public var ingredients: [RecipeLine] = []
    public var steps: [RecipeLine] = []
    public var servings: Int?
    public var servingsNote: String = ""
    public var prepMinutes: Int?
    public var cookMinutes: Int?
    public var totalMinutes: Int?
    public var videoURL: URL?
    public var sourceURL: URL?
    /// Where the recipe came from when that is not a web link.
    public var sourceName: String = ""
    public var notes: String = ""
    public var nutrition = Nutrition()
    public var tags = RecipeTags()
    public var isFavorite = false
    public var createdAt: Date?
    /// Identifier in the system it was imported from, used to avoid duplicates.
    public var importID: String?
    public var photos: [Data] = []

    public init(title: String) {
        self.title = title
    }
}
