import OSLog
import SwiftData

extension ModelContext {
    /// Writes pending changes now. Autosave can lag by many seconds, long enough
    /// for a crash or a force quit to undo what the person just did.
    func saveNow() {
        do {
            try save()
        } catch {
            // The changes stay in the context, so autosave tries again.
            Logger(subsystem: "com.anubhav.keepmefit", category: "store")
                .error("Could not save: \(error)")
        }
    }

    func all<Model: PersistentModel>(_ type: Model.Type) -> [Model] {
        (try? fetch(FetchDescriptor<Model>())) ?? []
    }
}
