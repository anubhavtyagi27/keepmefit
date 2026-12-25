import Foundation

/// Suggests planner tags from words in a recipe. These are first guesses that the
/// person confirms in the review screen, so it leaves a tag empty rather than
/// guess without evidence.
public struct RecipeTagger: Sendable {
    public init() {}

    public func suggestTags(for recipe: RecipeDraft, categories: [String] = []) -> RecipeTags {
        let title = Words(recipe.title)
        let ingredientText = recipe.ingredients.filter { !$0.isHeading }.map(\.text).joined(separator: "\n")
        // Stocks and sauces name an animal without making it the main protein.
        let ingredients = Words(Self.removingFlavourings(ingredientText))
        let all = Words(recipe.title + "\n" + ingredientText)
        let hasIngredients = !ingredientText.isEmpty

        return RecipeTags(
            mealSlots: mealSlots(title: title, categories: categories),
            diet: diet(title: title, all: all, hasIngredients: hasIngredients),
            mainProtein: mainProtein(title: title, ingredients: ingredients, hasIngredients: hasIngredients)
        )
    }

    // MARK: Vocabulary

    private static let proteinWords: [(MainProtein, [String])] = [
        (.chicken, ["chicken", "murgh", "चिकन"]),
        (.seafood, ["shrimp", "prawn", "squid", "crab", "goong"]),
        (.fish, ["fish", "salmon", "tuna", "rayfish", "kingfish", "catfish", "मछली"]),
        (.redMeat, ["mutton", "lamb", "beef", "pork", "bacon", "ham"]),
        (.egg, ["egg", "anda", "अंडा", "अंडे"]),
        (.paneer, ["paneer", "पनीर"]),
        (.soy, ["soy", "soya", "tofu", "tempeh", "tempayy", "edamame"]),
        (.legumes, ["chickpea", "lentil", "dal", "lobhia", "black-eyed pea", "rajma", "bean sprout",
                    "kidney bean", "horse gram", "moong", "chana", "besan", "gram flour", "दाल", "चना"]),
        (.dairy, ["cheese", "feta", "parmesan", "yogurt", "curd", "milk", "दही"])
    ]

    private static let meatProteins: Set<MainProtein> = [.chicken, .fish, .seafood, .redMeat]

    private static func removingFlavourings(_ text: String) -> String {
        var result = text.lowercased()
        let flavourings = [
            "chicken stock", "chicken broth", "fish sauce", "oyster sauce", "soy sauce", "soya sauce",
            "anchovy fillet", "green beans", "baking soda"
        ]
        for phrase in flavourings {
            result = result.replacingOccurrences(of: phrase, with: " ")
        }
        return result
    }

    // MARK: Rules

    private func diet(title: Words, all: Words, hasIngredients: Bool) -> Diet? {
        let meatWords = Self.proteinWords
            .filter { Self.meatProteins.contains($0.0) }
            .flatMap(\.1) + ["anchovy", "fish sauce", "oyster sauce", "chicken stock", "chicken broth"]
        // An optional or substitute mention ("for a vegetarian version") does not
        // change the answer: any meat word counts, and review can correct it.
        if all.contains(anyOf: meatWords) { return .nonVegetarian }
        if all.contains(anyOf: ["egg", "anda", "अंडा", "अंडे"]) { return .egg }
        if hasIngredients || title.contains(anyOf: ["veg", "vegetable", "vegetarian", "paneer"]) {
            return .vegetarian
        }
        return nil
    }

    private func mainProtein(title: Words, ingredients: Words, hasIngredients: Bool) -> MainProtein? {
        // The title says what a dish is about better than the ingredient list does.
        for source in [title, ingredients] {
            if let match = Self.proteinWords.first(where: { source.contains(anyOf: $0.1) }) {
                return match.0
            }
        }
        return hasIngredients ? MainProtein.none : nil
    }

    private func mealSlots(title: Words, categories: [String]) -> Set<MealSlot> {
        let categories = Set(categories.map { $0.lowercased() })
        if categories.contains("breakfast")
            || title.contains(anyOf: ["breakfast", "poha", "dhokla", "pancake", "upma", "idli", "dosa", "paratha"]) {
            return [.breakfast]
        }
        if title.contains(anyOf: ["tea", "cutlet", "snack"]) { return [.snack] }
        // Soups, salads, curries and mains suit either of the main meals.
        let mains = ["soup", "salad", "curry", "sabji", "masala", "pasta", "spaghetti", "noodle", "bowl",
                     "rasam", "tikka", "chicken", "paneer", "keema", "rice", "biryani", "shrimp", "prawn",
                     "fish", "stir-fried", "datshi", "सलाद"]
        if categories.contains("soup") || categories.contains("salads") || title.contains(anyOf: mains) {
            return [.lunch, .dinner]
        }
        return []
    }
}

/// Whole-word matching, so that "ham" does not match "graham" or "egg" "eggplant".
/// Simple English plurals match their singular.
struct Words {
    private let padded: String

    init(_ text: String) {
        let tokens = text.lowercased()
            .split { !($0.isLetter || $0.isNumber || $0 == "-" || $0.unicodeScalars.allSatisfy { $0.properties.generalCategory == .nonspacingMark }) }
            .map(String.init)
        padded = " " + tokens.joined(separator: " ") + " "
    }

    func contains(anyOf phrases: [String]) -> Bool {
        phrases.contains { phrase in
            ["", "s", "es"].contains { padded.contains(" \(phrase)\($0) ") }
        }
    }
}
