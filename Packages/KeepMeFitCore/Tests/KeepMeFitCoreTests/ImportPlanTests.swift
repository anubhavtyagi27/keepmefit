import Testing
@testable import KeepMeFitCore

@Suite struct ImportPlanTests {
    private func draft(_ title: String, id: String?) -> RecipeDraft {
        var draft = RecipeDraft(title: title)
        draft.importID = id
        return draft
    }

    @Test func skipsKnownAndRepeatedRecipes() {
        let plan = ImportPlan(
            drafts: [draft("Old", id: "a"), draft("New", id: "b"), draft("Again", id: "b"),
                     draft("No id", id: nil), draft("Empty id", id: "")],
            existingIDs: ["a"]
        )
        #expect(plan.additions.map(\.title) == ["New", "No id", "Empty id"])
        #expect(plan.skipped == 2)
    }
}
