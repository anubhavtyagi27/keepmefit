import Foundation
import KeepMeFitCore
import SwiftData

/// Writes to the recipe library.
struct RecipeStore {
    let context: ModelContext

    @discardableResult
    func insert(_ draft: RecipeDraft) -> RecipeRecord {
        let record = add(draft)
        context.saveNow()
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
        context.saveNow()
    }

    func delete(_ record: RecipeRecord) {
        PlanStore(context: context).forget(recipeID: record.id)
        context.delete(record)
        context.saveNow()
    }

    /// Saves a recipe from a web link, unless it is already here. Returns its title.
    func importWeb(_ url: URL) async -> String {
        let id = url.absoluteString
        if let known = context.all(RecipeRecord.self).first(where: { $0.importID == id }) {
            // An earlier attempt may have saved only the link, so try again.
            if known.ingredientsText.isEmpty, known.stepsText.isEmpty {
                await fill(known, from: url)
            }
            return known.title
        }
        let draft = await WebImporter().recipe(from: url)
        return insert(draft).title
    }

    /// Reads the page again for a recipe that has no content, keeping what the
    /// person added themselves.
    private func fill(_ record: RecipeRecord, from url: URL) async {
        var draft = await WebImporter().recipe(from: url)
        guard !draft.ingredients.isEmpty || !draft.steps.isEmpty else { return }
        let current = record.draft
        draft.notes = current.notes
        draft.isFavorite = current.isFavorite
        draft.createdAt = current.createdAt
        if !current.photos.isEmpty { draft.photos = current.photos }
        if record.tagsReviewedAt != nil { draft.tags = current.tags }
        update(record, with: draft)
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
        record.photos = photos.enumerated().map { RecipePhoto(data: PhotoScaler.scaled($0.element), position: $0.offset) }
    }
}
