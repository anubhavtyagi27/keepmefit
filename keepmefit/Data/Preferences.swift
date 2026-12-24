import Foundation
import KeepMeFitCore

/// Settings kept in user defaults.
enum Preferences {
    static let plannerKey = "plannerSettings"
    static let healthKey = "writesToHealth"

    static func planner(from data: Data) -> PlannerSettings {
        (try? JSONDecoder().decode(PlannerSettings.self, from: data)) ?? PlannerSettings()
    }

    static func data(for settings: PlannerSettings) -> Data {
        (try? JSONEncoder().encode(settings)) ?? Data()
    }

    static var planner: PlannerSettings {
        planner(from: UserDefaults.standard.data(forKey: plannerKey) ?? Data())
    }

    static var writesToHealth: Bool {
        UserDefaults.standard.bool(forKey: healthKey)
    }
}
