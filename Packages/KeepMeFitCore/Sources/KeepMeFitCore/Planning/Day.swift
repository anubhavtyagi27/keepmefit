import Foundation

/// A calendar day with no time or time zone, stored as a day count so that
/// travelling never moves a planned meal to another date.
public struct Day: Hashable, Comparable, Codable, Sendable {
    public let number: Int

    public init(number: Int) {
        self.number = number
    }

    /// The day that `date` falls on in the given calendar's time zone.
    public init(_ date: Date, calendar: Calendar = .current) {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        let parts = gregorian.dateComponents([.year, .month, .day], from: date)
        let midnight = Self.utc.date(from: parts) ?? date
        number = Int((midnight.timeIntervalSinceReferenceDate / 86_400).rounded())
    }

    /// Noon on this day in the given calendar's time zone, for display.
    public func date(calendar: Calendar = .current) -> Date {
        let utcNoon = Date(timeIntervalSinceReferenceDate: Double(number) * 86_400 + 43_200)
        let parts = Self.utc.dateComponents([.year, .month, .day], from: utcNoon)
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        var noon = parts
        noon.hour = 12
        return gregorian.date(from: noon) ?? utcNoon
    }

    /// 1 is Sunday, 7 is Saturday, as in `Calendar`.
    public var weekday: Int {
        // Day 0, 1 January 2001, was a Monday.
        (((number + 1) % 7) + 7) % 7 + 1
    }

    public var isWeekend: Bool { weekday == 1 || weekday == 7 }

    /// The seven days starting on the Monday of this day's week.
    public var week: [Day] {
        let monday = number - (weekday + 5) % 7
        return (0..<7).map { Day(number: monday + $0) }
    }

    public func advanced(by days: Int) -> Day {
        Day(number: number + days)
    }

    public static func < (lhs: Day, rhs: Day) -> Bool { lhs.number < rhs.number }

    private static let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }()
}

extension MealSlot {
    /// The order meals happen in during a day.
    public var order: Int {
        switch self {
        case .breakfast: 0
        case .lunch: 1
        case .snack: 2
        case .dinner: 3
        }
    }

    /// The hour after which a meal on the current day has probably happened.
    public var overHour: Int {
        switch self {
        case .breakfast: 11
        case .lunch: 15
        case .snack: 18
        case .dinner: 21
        }
    }

    public static var inDayOrder: [MealSlot] { allCases.sorted { $0.order < $1.order } }

    /// Whether a meal at this slot on `day` is in the past, so it can be reviewed.
    public func isOver(on day: Day, today: Day, hour: Int) -> Bool {
        day < today || (day == today && hour >= overHour)
    }
}
