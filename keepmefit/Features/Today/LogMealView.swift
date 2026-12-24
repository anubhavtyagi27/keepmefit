import KeepMeFitCore
import SwiftData
import SwiftUI

struct LogTarget: Identifiable {
    let day: Day
    let slot: MealSlot
    var id: String { "\(day.number)-\(slot.rawValue)" }
}

/// Records a meal from a recipe, something recent, or a line of text.
struct LogMealView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \RecipeRecord.title) private var recipes: [RecipeRecord]
    @Query(sort: \MealLog.loggedAt, order: .reverse) private var meals: [MealLog]

    let target: LogTarget
    @State private var slot: MealSlot
    @State private var date: Date
    @State private var portions: Double
    @State private var search = ""

    init(target: LogTarget) {
        self.target = target
        _slot = State(initialValue: target.slot)
        _date = State(initialValue: target.day.date())
        _portions = State(initialValue: Double(Preferences.planner.servingsPerMeal))
    }

    /// Recent meals that were typed rather than picked from the library.
    private var recentOther: [String] {
        var seen = Set<String>()
        return meals.filter { $0.recipeID == nil }.map(\.title)
            .filter { seen.insert($0.lowercased()).inserted }
            .prefix(5).map(\.self)
    }

    private var typed: String {
        search.trimmingCharacters(in: .whitespaces)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    DatePicker("Day", selection: $date, in: ...Calendar.current.startOfDay(for: .now).addingTimeInterval(86_399),
                               displayedComponents: .date)
                    Picker("Meal", selection: $slot) {
                        ForEach(MealSlot.inDayOrder, id: \.self) { Text($0.name).tag($0) }
                    }
                    Stepper("Portions: \(portions.formatted())", value: $portions, in: 0.5...10, step: 0.5)
                }

                if !typed.isEmpty {
                    Button("Log \"\(typed)\"") { save(nil, title: typed) }
                } else if !recentOther.isEmpty {
                    Section("Recent") {
                        ForEach(recentOther, id: \.self) { title in
                            Button(title) { save(nil, title: title) }
                        }
                    }
                }

                Section("Recipes") {
                    ForEach(recipes.filter { typed.isEmpty || $0.title.localizedStandardContains(typed) }) { recipe in
                        Button(recipe.title) { save(recipe, title: recipe.title) }
                    }
                }
            }
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always),
                        prompt: "Find a recipe or type what you ate")
            .navigationTitle("Log a meal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private func save(_ recipe: RecipeRecord?, title: String) {
        PlanStore(context: context).log(day: Day(date), slot: slot, recipe: recipe,
                                        title: title, portions: portions)
        dismiss()
    }
}
