import KeepMeFitCore
import SwiftData
import SwiftUI

/// The evening check-in: answer today's meals and any missed ones, then close.
struct QuickReviewView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var entries: [PlanEntry]
    @Query private var meals: [MealLog]
    @Query private var recipes: [RecipeRecord]
    @State private var logging: LogTarget?

    private var today: Day { Day(.now) }

    private var titles: [UUID: String] {
        Dictionary(recipes.map { ($0.id, $0.title) }, uniquingKeysWith: { first, _ in first })
    }

    /// Everything unanswered from the past week, including today.
    private var waiting: [PlanEntry] {
        entries.filter {
            $0.status == .planned && $0.day <= today && $0.day.number >= today.number - 7
                && titles[$0.recipeID] != nil
        }
        .sorted { ($0.dayNumber, $0.slot.order) < ($1.dayNumber, $1.slot.order) }
    }

    var body: some View {
        NavigationStack {
            List {
                if waiting.isEmpty {
                    Label("All planned meals are answered", systemImage: "checkmark.circle")
                } else {
                    Section("Did you eat these?") {
                        ForEach(waiting) { entry in
                            MealReviewRow(entry: entry, title: titles[entry.recipeID] ?? "") {
                                logging = LogTarget(day: entry.day, slot: entry.slot)
                            }
                        }
                        if waiting.count > 1 {
                            Button("Ate all as planned", systemImage: "checkmark.circle") {
                                PlanStore(context: context).confirmAll(waiting)
                            }
                        }
                    }
                }
                Section("Anything else today?") {
                    Button("Log another meal or snack", systemImage: "plus") {
                        logging = LogTarget(day: today, slot: .current())
                    }
                }
            }
            .navigationTitle("Check in")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(item: $logging) { LogMealView(target: $0) }
        }
    }
}
