import AppIntents
import Foundation

/// Answers "what's for dinner?" without opening the app.
nonisolated struct TodaysMenuIntent: AppIntent {
    static let title: LocalizedStringResource = "What's cooking today"
    static let description = IntentDescription("Reads out today's planned meals.")

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let meals = Glance.read().meals(on: Glance.dayNumber(.now))
        let menu = meals.map { "\($0.slot): \($0.title)" }.joined(separator: ". ")
        return .result(dialog: "\(menu.isEmpty ? "Nothing is planned for today." : menu)")
    }
}

/// Makes the intents available to Siri, Spotlight and the Action button with no setup.
nonisolated struct KeepMeFitShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: TodaysMenuIntent(),
                    phrases: ["What's cooking in \(.applicationName)", "What's for dinner in \(.applicationName)"],
                    shortTitle: "Today's menu", systemImageName: "fork.knife")
        AppShortcut(intent: OpenScreenIntent(screen: .log),
                    phrases: ["Log a meal in \(.applicationName)"],
                    shortTitle: "Log a meal", systemImageName: "plus.circle")
        AppShortcut(intent: OpenScreenIntent(screen: .review),
                    phrases: ["Check in with \(.applicationName)"],
                    shortTitle: "Check in", systemImageName: "checkmark.circle")
        AppShortcut(intent: OpenScreenIntent(screen: .shopping),
                    phrases: ["Show my \(.applicationName) shopping list"],
                    shortTitle: "Shopping list", systemImageName: "basket")
    }
}
