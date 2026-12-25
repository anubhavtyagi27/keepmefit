import Foundation

/// What the widgets show. The app writes it; the database stays private to the app.
nonisolated struct Glance: Codable {
    struct Meal: Codable, Identifiable {
        /// The plan entry, so that a button can answer it.
        var id: UUID
        /// Days since 1 January 2001, as in the app.
        var day: Int
        var slot: String
        /// The hour after which the meal has probably happened.
        var overHour: Int
        var title: String
        var isLeftover: Bool
        var isEaten: Bool
    }

    var meals: [Meal] = []
    var toBuy: [String] = []

    static let group = "group.com.anubhav.keepmefit"
    private static let key = "glance"

    static func read() -> Glance {
        guard let data = UserDefaults(suiteName: group)?.data(forKey: key),
              let glance = try? JSONDecoder().decode(Glance.self, from: data) else { return Glance() }
        return glance
    }

    func write() {
        UserDefaults(suiteName: Self.group)?.set(try? JSONEncoder().encode(self), forKey: Self.key)
    }

    func meals(on day: Int) -> [Meal] {
        meals.filter { $0.day == day }.sorted { $0.overHour < $1.overHour }
    }

    /// The calendar date as a day number, matching the app's `Day`.
    static func dayNumber(_ date: Date, calendar: Calendar = .current) -> Int {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0)!
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        let midnight = utc.date(from: parts) ?? date
        return Int((midnight.timeIntervalSinceReferenceDate / 86_400).rounded())
    }
}
