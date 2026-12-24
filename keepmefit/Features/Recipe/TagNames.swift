import Foundation
import KeepMeFitCore

extension MealSlot {
    var name: String { rawValue.capitalized }
}

extension Diet {
    var name: String {
        switch self {
        case .vegetarian: "Vegetarian"
        case .egg: "Egg"
        case .nonVegetarian: "Non-vegetarian"
        }
    }
}

extension MainProtein {
    var name: String {
        switch self {
        case .redMeat: "Red meat"
        case .none: "No main protein"
        default: rawValue.capitalized
        }
    }
}
