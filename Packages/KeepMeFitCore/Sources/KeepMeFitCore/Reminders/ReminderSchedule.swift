import Foundation

public struct ReminderSettings: Codable, Equatable, Sendable {
    public var isOn = false
    /// Minutes after midnight.
    public var morningMinute = 8 * 60
    public var reviewMinute = 21 * 60 + 15
    public var planMinute = 18 * 60
    /// 1 is Sunday, 7 is Saturday.
    public var planWeekday = 1
    public var showsMorning = true

    public init() {}
}

public struct Reminder: Equatable, Sendable {
    public enum Kind: String, Sendable {
        /// What is planned to be cooked today.
        case today
        /// Confirm what was eaten.
        case review
        /// Fill next week.
        case plan
    }

    public var kind: Kind
    public var day: Day
    public var minute: Int
    public var title: String
    public var body: String

    public var id: String { "\(kind.rawValue)-\(day.number)" }
}

/// Decides which reminders are worth sending. A reminder is only scheduled when
/// there is something to do. The app rebuilds the list whenever the plan or the
/// log changes, so a reminder for something already done disappears.
public enum ReminderSchedule {
    /// Daily reminders stop after a week without the app being opened.
    public static let dailyDays = 7
    public static let planWeeks = 3

    public static func reminders(
        settings: ReminderSettings,
        planner: PlannerSettings,
        planned: [(slot: SlotKey, title: String)],
        logged: Set<SlotKey>,
        today: Day,
        minute: Int
    ) -> [Reminder] {
        guard settings.isOn else { return [] }
        var result: [Reminder] = []
        let pending = Dictionary(grouping: planned.filter { !logged.contains($0.slot) }, by: \.slot.day)

        func add(_ kind: Reminder.Kind, _ day: Day, _ at: Int, _ title: String, _ body: String) {
            if day > today || at > minute {
                result.append(Reminder(kind: kind, day: day, minute: at, title: title, body: body))
            }
        }

        for offset in 0 ..< dailyDays {
            let day = today.advanced(by: offset)
            let meals = (pending[day] ?? []).sorted { $0.slot.slot.order < $1.slot.slot.order }
            guard !meals.isEmpty else { continue }
            if settings.showsMorning {
                add(.today, day, settings.morningMinute, "On the menu today",
                    meals.map { "\($0.slot.slot.rawValue.capitalized): \($0.title)" }.joined(separator: "\n"))
            }
            add(.review, day, settings.reviewMinute, "How did today's meals go?",
                "Did you eat \(list(meals.map(\.title)))?")
        }

        let slotsPerWeek = planner.slots.count * 7
        for offset in 0 ..< planWeeks * 7 {
            let day = today.advanced(by: offset)
            guard day.weekday == settings.planWeekday else { continue }
            // The week starting after this day.
            let week = day.advanced(by: 1).week
            let next = week.contains(day) ? week.map { $0.advanced(by: 7) } : week
            let filled = Set(planned.map(\.slot).filter { next.contains($0.day) }).count
            guard filled * 2 < slotsPerWeek else { continue }
            add(.plan, day, settings.planMinute, "Plan next week",
                filled == 0 ? "Nothing is planned yet. Fill the week in one tap."
                    : "\(filled) of \(slotsPerWeek) meals are planned. Fill the rest.")
        }
        return result.sorted { ($0.day, $0.minute) < ($1.day, $1.minute) }
    }

    /// "a", "a and b", or "a, b and c".
    static func list(_ items: [String]) -> String {
        guard items.count > 1 else { return items.first ?? "" }
        return items.dropLast().joined(separator: ", ") + " and " + items[items.count - 1]
    }
}
