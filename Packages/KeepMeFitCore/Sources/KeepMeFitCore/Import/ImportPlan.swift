/// Decides which imported recipes are new. A recipe already in the library is
/// skipped rather than overwritten, so edits made in the app are never lost.
public struct ImportPlan: Sendable {
    public private(set) var additions: [RecipeDraft] = []
    public private(set) var skipped = 0

    public init(drafts: [RecipeDraft], existingIDs: Set<String>) {
        var seen = existingIDs
        for draft in drafts {
            if let id = draft.importID, !id.isEmpty, !seen.insert(id).inserted {
                skipped += 1
            } else {
                additions.append(draft)
            }
        }
    }
}
