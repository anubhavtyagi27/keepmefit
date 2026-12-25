import Foundation
import KeepMeFitCore
import Observation

/// Where the app is, so that reminders and links can open a screen directly.
@Observable
final class AppRouter {
    enum Page: Hashable {
        case today, week, recipes, groceries
    }

    /// Entry screens shown over whichever page is open.
    enum Screen: Identifiable, Equatable {
        case review
        case plan(weekOffset: Int)
        case log(LogTarget)
        case newIngredients([String], savedTitle: String?)

        var id: String {
            switch self {
            case .review: "review"
            case .plan(let offset): "plan-\(offset)"
            case .log(let target): "log-\(target.id)"
            case .newIngredients(let keys, _): "ingredients-\(keys.joined(separator: ","))"
            }
        }
    }

    var page = Page.today
    var screen: Screen?
    /// A short note confirming what a quick entry did.
    var notice: String?

    /// The week worth planning now: next week once the weekend has arrived.
    static func weekToPlan(today: Day = Day(.now)) -> Screen {
        .plan(weekOffset: today.isWeekend ? 1 : 0)
    }

    /// Handles `keepmefit://today`, `review`, `plan`, `log?slot=lunch` and `shopping`.
    func open(_ url: URL) {
        guard url.scheme == "keepmefit" else { return }
        screen = nil
        switch url.host() {
        case "today": page = .today
        case "review": screen = .review
        case "plan": screen = Self.weekToPlan()
        case "log":
            let slot = URLComponents(url: url, resolvingAgainstBaseURL: false)?
                .queryItems?.first { $0.name == "slot" }?.value.flatMap(MealSlot.init(rawValue:))
            screen = .log(LogTarget(day: Day(.now), slot: slot ?? .current()))
        case "shopping": page = .groceries
        default: break
        }
    }
}

extension MealSlot {
    /// The meal most likely being eaten or cooked at this time of day.
    static func current(at date: Date = .now) -> MealSlot {
        let hour = Calendar.current.component(.hour, from: date)
        return inDayOrder.first { hour < $0.overHour } ?? .dinner
    }
}
