import ActivityKit
import Foundation
import KeepMeFitCore
import Observation
import OSLog
import UserNotifications

/// The cooking in progress. It is saved, so that the Dynamic Island buttons
/// still work after the app has been closed.
@Observable
final class Cooking {
    struct Session: Codable {
        var recipeID: UUID
        var title: String
        var steps: [String]
        var index = 0
        var timerEnds: Date?
        /// Starts at 1. The timer keeps running while other steps are read.
        var timerStep: Int?
    }

    private static let key = "cookingSession"
    private static let timerAlert = "cookingTimer"
    private(set) var session: Session?

    init() {
        session = UserDefaults.standard.data(forKey: Self.key)
            .flatMap { try? JSONDecoder().decode(Session.self, from: $0) }
    }

    func start(recipeID: UUID, title: String, steps: [String]) {
        guard !steps.isEmpty else { return }
        // The same recipe keeps its place, picks up any edits and brings back a dismissed activity.
        if var current = session, current.recipeID == recipeID {
            current.title = title
            current.steps = steps
            current.index = min(current.index, steps.count - 1)
            session = current
            save()
            let isShowing = !Activity<CookingAttributes>.activities.isEmpty
            Task { await showActivity(restart: !isShowing) }
            return
        }
        session = Session(recipeID: recipeID, title: title, steps: steps)
        save()
        Task { await showActivity(restart: true) }
    }

    func move(_ offset: Int) async {
        guard var current = session else { return }
        let index = min(max(current.index + offset, 0), current.steps.count - 1)
        guard index != current.index else { return }
        current.index = index
        // A finished timer goes away with its step.
        if let ends = current.timerEnds, ends <= .now { current.timerEnds = nil }
        session = current
        save()
        await showActivity(restart: false)
    }

    func startTimer(minutes: Int) async {
        _ = await Reminders.requestPermission()
        guard var current = session else { return }
        current.timerEnds = .now.addingTimeInterval(Double(minutes) * 60)
        current.timerStep = current.index + 1
        session = current
        save()
        await showActivity(restart: false)
    }

    func finish() async {
        session = nil
        save()
        for activity in Activity<CookingAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }

    private func showActivity(restart: Bool) async {
        guard let session else { return }
        let state = CookingAttributes.ContentState(
            step: session.index + 1, stepCount: session.steps.count,
            // Activities have a small size limit.
            instruction: String(session.steps[session.index].prefix(300)), timerEnds: session.timerEnds)
        // Going stale when the timer ends is what redraws the activity while the app is closed.
        let content = ActivityContent(state: state, staleDate: session.timerEnds ?? .now.addingTimeInterval(4 * 3600))

        if !restart, let activity = Activity<CookingAttributes>.activities.first {
            await activity.update(content)
            return
        }
        for activity in Activity<CookingAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        do {
            _ = try Activity.request(attributes: CookingAttributes(title: session.title), content: content)
        } catch {
            // Cooking mode still works on screen without it.
            Logger(subsystem: "com.anubhav.keepmefit", category: "cooking").error("No activity: \(error)")
        }
    }

    private func save() {
        UserDefaults.standard.set(session.flatMap { try? JSONEncoder().encode($0) }, forKey: Self.key)
        Self.scheduleTimerAlert()
    }

    /// The phone rings for a running timer, even locked or with the app closed.
    static func scheduleTimerAlert() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [timerAlert])
        guard let data = UserDefaults.standard.data(forKey: key),
              let session = try? JSONDecoder().decode(Session.self, from: data),
              let ends = session.timerEnds, ends > .now else { return }
        let content = UNMutableNotificationContent()
        content.title = "Time is up"
        content.body = "\(session.title), step \(session.timerStep ?? session.index + 1)"
        content.sound = .default
        content.interruptionLevel = .active
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(ends.timeIntervalSinceNow, 1),
                                                        repeats: false)
        center.add(UNNotificationRequest(identifier: timerAlert, content: content, trigger: trigger))
    }
}
