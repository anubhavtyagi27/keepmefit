import Foundation
import KeepMeFitCore
import OSLog
import SwiftData

/// Writes to the recipe library.
struct RecipeStore {
    let context: ModelContext

    @discardableResult
    func insert(_ draft: RecipeDraft) -> RecipeRecord {
        let record = add(draft)
        save()
        return record
    }

    @discardableResult
    private func add(_ draft: RecipeDraft) -> RecipeRecord {
        let record = RecipeRecord(draft: draft)
        context.insert(record)
        replacePhotos(of: record, with: draft.photos)
        return record
    }

    func update(_ record: RecipeRecord, with draft: RecipeDraft) {
        let photosChanged = record.draft.photos != draft.photos
        record.apply(draft)
        if photosChanged {
            replacePhotos(of: record, with: draft.photos)
        }
        save()
    }

    func delete(_ record: RecipeRecord) {
        context.delete(record)
        save()
    }

    /// Writes pending changes now. Autosave can lag by many seconds, long enough
    /// for a crash or a force quit to undo what the person just did.
    func save() {
        do {
            try context.save()
        } catch {
            // The changes stay in the context, so autosave tries again.
            Logger(subsystem: "com.anubhav.keepmefit", category: "store")
                .error("Could not save: \(error)")
        }
    }

    /// Reads a Mela export and adds the recipes that are not already here.
    /// Returns a sentence describing what happened.
    func importMela(from url: URL) async throws -> String {
        let scoped = url.startAccessingSecurityScopedResource()
        defer {
            if scoped { url.stopAccessingSecurityScopedResource() }
        }
        // Parsing a large export is slow enough to keep off the main actor.
        let result = try await Task.detached {
            try MelaImporter().importFile(at: url)
        }.value

        let existing = try context.fetch(FetchDescriptor<RecipeRecord>()).compactMap(\.importID)
        let plan = ImportPlan(drafts: result.recipes, existingIDs: Set(existing))
        // One save for the whole batch, so a failure is reported to the person.
        for draft in plan.additions {
            add(draft)
        }
        try context.save()

        var parts = ["Added \(plan.additions.count)."]
        if plan.skipped > 0 { parts.append("Skipped \(plan.skipped) already in your library.") }
        if !result.failures.isEmpty { parts.append("Could not read \(result.failures.count).") }
        return parts.joined(separator: " ")
    }

    private func replacePhotos(of record: RecipeRecord, with photos: [Data]) {
        record.photos.forEach(context.delete)
        record.photos = photos.enumerated().map { RecipePhoto(data: $0.element, position: $0.offset) }
    }
}
