import KeepMeFitCore
import SwiftData
import SwiftUI
import UserNotifications

@main
struct keepmefitApp: App {
    @State private var cloud = CloudSync()
    @State private var router: AppRouter
    private let notifications: NotificationHandler
    @State private var cooking: Cooking

    init() {
        let router = AppRouter()
        _router = State(initialValue: router)
        // Set before launch finishes, so a tap that started the app is delivered.
        notifications = NotificationHandler { action, kind, day in
            Self.answer(action: action, kind: kind, day: Day(number: day), router: router)
        }
        UNUserNotificationCenter.current().delegate = notifications
        Reminders.registerActions()

        // Widgets, Control Center, Siri and the Dynamic Island act through these.
        let cooking = Cooking()
        _cooking = State(initialValue: cooking)
        AppActions.open = { router.open($0) }
        AppActions.moveStep = { await cooking.move($0) }
        AppActions.ate = { id in
            let context = Self.container.mainContext
            let store = PlanStore(context: context)
            context.all(PlanEntry.self).filter { $0.id == id }.forEach(store.confirmEaten)
            Outside.refresh(context)
        }
    }

    private static func answer(action: String, kind: String, day: Day, router: AppRouter) {
        if action == Reminders.ateAllAction {
            let context = container.mainContext
            PlanStore(context: context).confirmAll(context.all(PlanEntry.self).filter {
                $0.day == day && $0.status == .planned
            })
            Outside.refresh(context)
            return
        }
        switch Reminder.Kind(rawValue: kind) {
        case .review: router.screen = .review
        case .plan: router.screen = AppRouter.weekToPlan()
        case .today, nil: router.page = .today
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(cloud)
                .environment(router)
                .environment(cooking)
        }
        .modelContainer(Self.container)
    }

    /// The database stays in the app's own folder. With an app group, SwiftData
    /// would otherwise move to the shared one, which the share extension does not
    /// need, and could leave existing data behind.
    private static let container: ModelContainer = {
        let schema = Schema([
            RecipeRecord.self, RecipePhoto.self, PlanEntry.self, MealLog.self,
            PantryItem.self, CatalogueItem.self, ShoppingExtra.self
        ])
        do {
            return try ModelContainer(
                for: schema, configurations: ModelConfiguration(schema: schema, groupContainer: .none))
        } catch {
            // There is nothing useful to show without the database.
            fatalError("Could not open the database: \(error)")
        }
    }()
}
