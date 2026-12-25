import KeepMeFitCore
import SwiftData
import SwiftUI

/// Walks through recipes whose tags are still guesses, one at a time.
struct TagReviewView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(filter: #Predicate<RecipeRecord> { $0.tagsReviewedAt == nil }, sort: \RecipeRecord.title)
    private var pending: [RecipeRecord]
    @State private var skipped: Set<UUID> = []

    private var complete: [RecipeRecord] {
        pending.filter(\.tags.isComplete)
    }

    private var current: RecipeRecord? {
        pending.first { !skipped.contains($0.id) }
    }

    var body: some View {
        NavigationStack {
            Group {
                if let current {
                    TagReviewForm(recipe: current) { skipped.insert(current.id) }
                        .id(current.id)
                } else {
                    ContentUnavailableView(
                        pending.isEmpty ? "All recipes reviewed" : "\(pending.count) skipped for now",
                        systemImage: "checkmark.circle"
                    )
                }
            }
            .navigationTitle("\(pending.count) to review")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                if complete.count > 1 {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Accept \(complete.count) suggestions") {
                            for recipe in complete {
                                recipe.tagsReviewedAt = .now
                                recipe.updatedAt = .now
                            }
                            context.saveNow()
                        }
                    }
                }
            }
        }
    }
}

private struct TagReviewForm: View {
    @Environment(\.modelContext) private var context
    let recipe: RecipeRecord
    let onSkip: () -> Void
    @State private var tags: RecipeTags

    init(recipe: RecipeRecord, onSkip: @escaping () -> Void) {
        self.recipe = recipe
        self.onSkip = onSkip
        _tags = State(initialValue: recipe.tags)
    }

    var body: some View {
        Form {
            Section(recipe.title) {
                let lines = recipe.ingredients.map(\.text)
                Text(lines.isEmpty ? "No ingredients saved." : lines.joined(separator: ", "))
                    .foregroundStyle(.secondary)
                    .lineLimit(6)
            }
            Section("Planning tags") {
                TagFields(tags: $tags)
            }
            Section {
                Button("Confirm") {
                    recipe.tags = tags
                    recipe.tagsReviewedAt = .now
                    recipe.updatedAt = .now
                    context.saveNow()
                }
                .disabled(!tags.isComplete)
                Button("Skip", action: onSkip)
            } footer: {
                if !tags.isComplete {
                    Text("Pick at least one meal, a diet and a main protein.")
                }
            }
        }
    }
}
