import ActivityKit
import Foundation
import KeepMeFitCore
import Observation
import OSLog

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
    }

    private static let key = "cookingSession"
    private(set) var session: Session?

    init() {
        session = UserDefaults.standard.data(forKey: Self.key)
            .flatMap { try? JSONDecoder().decode(Session.self, from: $0) }
    }

    func start(recipeID: UUID, title: String, steps: [String]) {
        guard !steps.isEmpty else { return }
        if session?.recipeID == recipeID { return }
        session = Session(recipeID: recipeID, title: title, steps: steps)
        save()
        Task { await showActivity(restart: true) }
    }

    func move(_ offset: Int) async {
        guard var current = session else { return }
        let index = min(max(current.index + offset, 0), current.steps.count - 1)
        guard index != current.index else { return }
        current.index = index
        current.timerEnds = nil
        session = current
        save()
        await showActivity(restart: false)
    }

    func startTimer(minutes: Int) async {
        session?.timerEnds = .now.addingTimeInterval(Double(minutes) * 60)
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
        let content = ActivityContent(state: state, staleDate: .now.addingTimeInterval(4 * 3600))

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
    }
}
