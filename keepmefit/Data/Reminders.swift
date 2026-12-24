import Foundation
import KeepMeFitCore
import OSLog
import SwiftData
import UserNotifications

/// Local notifications to plan and to log. Nothing leaves the phone.
enum Reminders {
    static let key = "reminderSettings"
    static let reviewCategory = "review"
    static let ateAllAction = "ateAll"

    static func settings(from data: Data) -> ReminderSettings {
        (try? JSONDecoder().decode(ReminderSettings.self, from: data)) ?? ReminderSettings()
    }

    static func data(for settings: ReminderSettings) -> Data {
        (try? JSONEncoder().encode(settings)) ?? Data()
    }

    static var settings: ReminderSettings {
        settings(from: UserDefaults.standard.data(forKey: key) ?? Data())
    }

    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    /// Lets the evening reminder be answered without opening the app.
    static func registerActions() {
        let ateAll = UNNotificationAction(identifier: ateAllAction, title: "Ate as planned")
        let other = UNNotificationAction(identifier: "other", title: "Something changed", options: .foreground)
        UNUserNotificationCenter.current().setNotificationCategories([
            UNNotificationCategory(identifier: reviewCategory, actions: [ateAll, other], intentIdentifiers: [])
        ])
    }

    /// Replaces every pending reminder with what the current plan and log call for.
    static func reschedule(_ context: ModelContext, now: Date = .now) {
        let titles = Dictionary(context.all(RecipeRecord.self).map { ($0.id, $0.title) },
                                uniquingKeysWith: { first, _ in first })
        let planned = context.all(PlanEntry.self).filter { $0.status == .planned }.compactMap { entry in
            titles[entry.recipeID].map { (slot: SlotKey(entry.day, entry.slot), title: $0) }
        }
        let logged = Set(context.all(MealLog.self).map { SlotKey($0.day, $0.slot) })
        let time = Calendar.current.dateComponents([.hour, .minute], from: now)
        let reminders = ReminderSchedule.reminders(
            settings: settings, planner: Preferences.planner, planned: planned, logged: logged,
            today: Day(now), minute: (time.hour ?? 0) * 60 + (time.minute ?? 0))

        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        Cooking.scheduleTimerAlert()
        for reminder in reminders {
            let content = UNMutableNotificationContent()
            content.title = reminder.title
            content.body = reminder.body
            content.sound = .default
            content.userInfo = ["kind": reminder.kind.rawValue, "day": reminder.day.number]
            if reminder.kind == .review { content.categoryIdentifier = reviewCategory }
            var date = Calendar.current.dateComponents([.year, .month, .day], from: reminder.day.date())
            date.hour = reminder.minute / 60
            date.minute = reminder.minute % 60
            let trigger = UNCalendarNotificationTrigger(dateMatching: date, repeats: false)
            center.add(UNNotificationRequest(identifier: reminder.id, content: content, trigger: trigger)) { error in
                if let error {
                    Logger(subsystem: "com.anubhav.keepmefit", category: "reminders")
                        .error("Could not schedule a reminder: \(error)")
                }
            }
        }
    }
}

/// Receives taps on reminders.
nonisolated final class NotificationHandler: NSObject, UNUserNotificationCenterDelegate {
    private let respond: @MainActor @Sendable (_ action: String, _ kind: String, _ day: Int) -> Void

    init(respond: @escaping @MainActor @Sendable (String, String, Int) -> Void) {
        self.respond = respond
    }

    // UIKit must hear back on the main thread, or it aborts.
    @MainActor
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        let info = response.notification.request.content.userInfo
        let action = response.actionIdentifier
        let kind = info["kind"] as? String ?? ""
        let day = info["day"] as? Int ?? 0
        respond(action, kind, day)
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
