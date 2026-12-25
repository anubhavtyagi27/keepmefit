import Testing
@testable import KeepMeFitCore

struct ReminderTests {
    // Day 0 was a Monday, so day 6 is a Sunday.
    private let monday = Day(number: 0)

    private var on: ReminderSettings {
        var settings = ReminderSettings()
        settings.isOn = true
        return settings
    }

    private func make(_ planned: [(SlotKey, String)], logged: Set<SlotKey> = [], today: Day? = nil,
                      minute: Int = 0, settings: ReminderSettings? = nil) -> [Reminder] {
        ReminderSchedule.reminders(
            settings: settings ?? on, planner: PlannerSettings(),
            planned: planned.map { (slot: $0.0, title: $0.1) }, logged: logged,
            today: today ?? monday, minute: minute)
    }

    @Test func nothingWhenOff() {
        #expect(make([(SlotKey(monday, .dinner), "Dal")], settings: ReminderSettings()).isEmpty)
    }

    @Test func morningAndReviewForPlannedDaysOnly() {
        let reminders = make([(SlotKey(monday, .dinner), "Dal"), (SlotKey(monday, .lunch), "Poha")])
        let daily = reminders.filter { $0.kind != .plan }
        #expect(daily.map(\.kind) == [.today, .review])
        #expect(daily[0].body == "Lunch: Poha\nDinner: Dal")
        #expect(daily[1].body == "Did you eat Poha and Dal?")
    }

    @Test func confirmedMealsAreNotAskedAbout() {
        let slot = SlotKey(monday, .dinner)
        #expect(make([(slot, "Dal")], logged: [slot]).allSatisfy { $0.kind == .plan })
    }

    @Test func pastTimesAreSkipped() {
        let reminders = make([(SlotKey(monday, .dinner), "Dal")], minute: 9 * 60)
        #expect(reminders.filter { $0.kind != .plan }.map(\.kind) == [.review])
    }

    @Test func dailyRemindersStopAfterAWeek() {
        let planned = (0 ..< 20).map { (SlotKey(Day(number: $0), .dinner), "Dal") }
        let reviews = make(planned).filter { $0.kind == .review }
        #expect(reviews.count == ReminderSchedule.dailyDays)
    }

    @Test func asksToPlanOnSundayOnlyWhenTheNextWeekIsThin() {
        let sunday = Day(number: 6)
        #expect(make([]).filter { $0.kind == .plan }.map(\.day.number) == [6, 13, 20])

        let full = (7 ..< 14).flatMap { day in
            [MealSlot.breakfast, .lunch, .dinner].map { (SlotKey(Day(number: day), $0), "Dal") }
        }
        #expect(make(full, today: sunday).filter { $0.kind == .plan }.map(\.day.number) == [13, 20])
    }

    @Test func aMidweekPlanDayLooksAtTheFollowingWeek() {
        var settings = on
        settings.planWeekday = 6  // Friday, day 4.
        let thisWeek = (0 ..< 7).flatMap { day in
            MealSlot.inDayOrder.map { (SlotKey(Day(number: day), $0), "Dal") }
        }
        let plans = make(thisWeek, settings: settings).filter { $0.kind == .plan }
        #expect(plans.first?.day.number == 4)
    }
}
