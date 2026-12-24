import Foundation

/// A rough level is enough to plan with, and quick to keep up to date.
public enum StockLevel: String, Codable, CaseIterable, Sendable {
    case have, low, out
}

public struct PantryState: Equatable, Sendable {
    public var key: String
    public var level: StockLevel
    /// Days it was bought, oldest first.
    public var bought: [Day]
    /// Days a logged meal used it.
    public var used: [Day]

    public init(key: String, level: StockLevel, bought: [Day] = [], used: [Day] = []) {
        self.key = key
        self.level = level
        self.bought = bought
        self.used = used
    }
}

public enum ReorderReason: Equatable, Sendable {
    case markedLow, markedOut
    case usuallyUsedUp(meals: Int)
    case pastShelfLife(days: Int)
}

public enum Reorder {
    private static let perishables: [String: Int] = [
        "milk": 3, "yogurt": 7, "paneer": 5, "chicken": 2, "chicken thigh": 2, "chicken breast": 2,
        "fish": 2, "shrimp": 2, "spinach": 4, "spinach leaves": 4, "coriander leaves": 5, "mint leaves": 5,
        "tomato": 7, "cucumber": 7, "capsicum": 8, "carrot": 14, "mushroom": 4, "bok choy": 4,
        "broccoli": 5, "avocado": 4, "lettuce": 5, "arugula leaves": 4, "strawberry": 3, "tofu": 7,
        "egg": 21, "onion": 30, "potato": 30, "garlic": 30, "ginger": 21, "lemon": 14, "lime": 14
    ]

    /// Days past its shelf life after which a fresh item is no longer suggested.
    static let lapse = 14

    /// Days a fresh item keeps, or `nil` for things that last.
    public static func shelfLife(of key: String) -> Int? {
        perishables[key]
    }

    /// Whether the item can still be counted on for planning.
    public static func isAtHome(_ item: PantryState, today: Day) -> Bool {
        guard item.level != .out else { return false }
        guard let life = shelfLife(of: item.key), let last = item.bought.last else { return true }
        return today.number - last.number <= life
    }

    /// Why to buy an item again, or `nil` if there is no reason yet.
    public static func reason(for item: PantryState, today: Day) -> ReorderReason? {
        if item.level == .out { return .markedOut }
        if item.level == .low { return .markedLow }
        guard let last = item.bought.last else { return nil }
        let age = today.number - last.number
        if let life = shelfLife(of: item.key) {
            // Fresh food is only suggested for a while after it goes off.
            // Otherwise something bought once would stay on the list for ever.
            if age > life + lapse { return nil }
            if age > life { return .pastShelfLife(days: age) }
        }
        // Learn how many meals a purchase usually lasts from the gaps between purchases.
        let gaps = zip(item.bought, item.bought.dropFirst()).map { start, end in
            item.used.filter { $0 >= start && $0 < end }.count
        }.filter { $0 > 0 }
        guard !gaps.isEmpty else { return nil }
        let usual = Int((Double(gaps.reduce(0, +)) / Double(gaps.count)).rounded())
        let since = item.used.filter { $0 >= last }.count
        return since >= usual ? .usuallyUsedUp(meals: since) : nil
    }
}

public struct ShoppingNeed: Equatable, Sendable {
    public var key: String
    /// Recipes in the plan that call for it.
    public var recipes: [String]
    public var reason: ReorderReason?
}

public enum ShoppingList {
    /// What to buy: ingredients of planned cooking that are not at home, then
    /// anything due for reorder.
    public static func needs(planned: [(recipe: String, keys: Set<String>)], pantry: [PantryState],
                             today: Day) -> [ShoppingNeed] {
        let atHome = Set(pantry.filter { Reorder.isAtHome($0, today: today) && $0.level == .have }.map(\.key))
        var needed: [String: [String]] = [:]
        for meal in planned {
            for key in meal.keys where !atHome.contains(key) && !IngredientName.staples.contains(key) {
                if needed[key]?.contains(meal.recipe) != true {
                    needed[key, default: []].append(meal.recipe)
                }
            }
        }
        var reasons: [String: ReorderReason] = [:]
        for item in pantry {
            reasons[item.key] = Reorder.reason(for: item, today: today)
        }
        return Set(needed.keys).union(reasons.keys).sorted().map {
            ShoppingNeed(key: $0, recipes: needed[$0] ?? [], reason: reasons[$0])
        }
    }
}
