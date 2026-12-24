import ActivityKit
import Foundation

/// The recipe being cooked, shown on the Lock Screen and in the Dynamic Island.
nonisolated struct CookingAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        /// Starts at 1.
        var step: Int
        var stepCount: Int
        var instruction: String
        /// A running timer for this step, if one was started.
        var timerEnds: Date?
    }

    var title: String
}
