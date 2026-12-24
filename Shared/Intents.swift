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
nonisolated enum QuickScreen: String, AppEnum {
    case log, review, plan, shopping

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Screen"
    static let caseDisplayRepresentations: [QuickScreen: DisplayRepresentation] = [
        .log: "Log a meal", .review: "Check in", .plan: "Plan the week", .shopping: "Shopping list"
    ]
}

nonisolated struct OpenScreenIntent: AppIntent {
    static let title: LocalizedStringResource = "Open a KeepMeFit screen"
    static let openAppWhenRun = true

    @Parameter(title: "Screen")
    var screen: QuickScreen

    init() {}

    init(screen: QuickScreen) {
        self.screen = screen
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        if let url = URL(string: "keepmefit://\(screen.rawValue)") { AppActions.open(url) }
        return .result()
    }
}
