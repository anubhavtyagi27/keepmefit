import AppIntents
import Foundation

/// What buttons outside the app can ask of it. The app fills these in when it
/// starts. The intents below are built into the widgets too, but run in the app.
@MainActor
enum AppActions {
    static var ate: (UUID) -> Void = { _ in }
    static var open: (URL) -> Void = { _ in }
    static var moveStep: (Int) async -> Void = { _ in }
}

/// A `LiveActivityIntent` runs in the app's process, where the database is.
nonisolated struct AteMealIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Mark a planned meal as eaten"
    static let isDiscoverable = false

    @Parameter(title: "Meal")
    var meal: String

    init() {}

    init(meal: UUID) {
        self.meal = meal.uuidString
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        if let id = UUID(uuidString: meal) { AppActions.ate(id) }
        return .result()
    }
}

nonisolated struct CookingStepIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Move to another cooking step"
    static let isDiscoverable = false

    @Parameter(title: "Steps to move")
    var offset: Int

    init() {}

    init(offset: Int) {
        self.offset = offset
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        await AppActions.moveStep(offset)
        return .result()
    }
}

/// Screens that can be opened from Control Center, Siri, Spotlight or the Action button.
/// One intent for each: an `AppEnum` parameter arrived empty in the app on iOS 26.5.
@MainActor
private func openScreen(_ name: String) {
    if let url = URL(string: "keepmefit://\(name)") { AppActions.open(url) }
}

nonisolated struct OpenLogIntent: AppIntent {
    static let title: LocalizedStringResource = "Log a meal"
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        openScreen("log")
        return .result()
    }
}

nonisolated struct OpenCheckInIntent: AppIntent {
    static let title: LocalizedStringResource = "Meal check-in"
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        openScreen("review")
        return .result()
    }
}

nonisolated struct OpenShoppingIntent: AppIntent {
    static let title: LocalizedStringResource = "Show the shopping list"
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        openScreen("shopping")
        return .result()
    }
}
