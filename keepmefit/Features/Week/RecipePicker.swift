import KeepMeFitCore
import SwiftData
import SwiftUI

/// Chooses the recipe for a slot, with the planner's best suggestions first.
struct RecipePicker: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \RecipeRecord.title) private var recipes: [RecipeRecord]

    let target: LogTarget
    @State private var suggested: [UUID] = []
    @State private var search = ""

    private var matching: [RecipeRecord] {
        recipes.filter { search.isEmpty || $0.title.localizedStandardContains(search) }
    }

    var body: some View {
        NavigationStack {
            List {
                let best = suggested.prefix(5).compactMap { id in matching.first { $0.id == id } }
                if !best.isEmpty {
                    Section("Suggested") {
                        ForEach(best) { choice($0) }
                    }
                }
                Section("All recipes") {
                    ForEach(matching) { choice($0) }
                }
            }
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always))
            .navigationTitle(target.slot.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .onAppear {
                suggested = PlanStore(context: context).suggestions(day: target.day, slot: target.slot)
            }
        }
    }

    private func choice(_ recipe: RecipeRecord) -> some View {
        Button(recipe.title) {
            PlanStore(context: context).assign(recipe, day: target.day, slot: target.slot)
            dismiss()
        }
        .tint(.primary)
    }
}
