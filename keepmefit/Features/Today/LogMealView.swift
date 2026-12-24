import KeepMeFitCore
import SwiftData
import SwiftUI

struct LogTarget: Identifiable, Equatable {
    let day: Day
    let slot: MealSlot
    var id: String { "\(day.number)-\(slot.rawValue)" }
}

/// Records a meal from a recipe, something recent, or a line of text.
struct LogMealView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(AppRouter.self) private var router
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

    @Query private var entries: [PlanEntry]
    @State private var offeringToSave: String?

    private struct Choice: Identifiable {
        var recipe: RecipeRecord?
        var title: String
        var id: String { recipe?.id.uuidString ?? title.lowercased() }
    }

    private var day: Day { Day(date) }

    /// What was planned for this meal: the most likely answer, so it comes first.
    private var planned: [Choice] {
        entries.filter { $0.day == day && $0.slot == slot && $0.status == .planned }
            .compactMap { entry in recipes.first { $0.id == entry.recipeID } }
            .map { Choice(recipe: $0, title: $0.title) }
    }

    /// What this person most often eats at this meal, recipe or not.
    private var usual: [Choice] {
        var counts: [String: (choice: Choice, count: Int, latest: Int)] = [:]
        for meal in meals where meal.slot == slot {
            let recipe = meal.recipeID.flatMap { id in recipes.first { $0.id == id } }
            let choice = Choice(recipe: recipe, title: recipe?.title ?? meal.title)
            let previous = counts[choice.id]
            counts[choice.id] = (choice, (previous?.count ?? 0) + 1, max(previous?.latest ?? 0, meal.dayNumber))
        }
        let taken = Set(planned.map(\.id))
        return counts.values.filter { !taken.contains($0.choice.id) }
            .sorted { ($0.count, $0.latest, $1.choice.title) > ($1.count, $1.latest, $0.choice.title) }
            .prefix(5).map(\.choice)
    }

    private var typed: String {
        search.trimmingCharacters(in: .whitespaces)
    }

    var body: some View {
        NavigationStack {
            List {
                if !typed.isEmpty {
                    Button("Log \"\(typed)\"") { logTyped() }
                } else {
                    if !planned.isEmpty {
                        Section("Planned") {
                            ForEach(planned) { button($0) }
                        }
                    }
                    if !usual.isEmpty {
                        Section("You often have") {
                            ForEach(usual) { button($0) }
                        }
                    }
                }

                Section {
                    DatePicker("Day", selection: $date, in: ...Calendar.current.startOfDay(for: .now).addingTimeInterval(86_399),
                               displayedComponents: .date)
                    Picker("Meal", selection: $slot) {
                        ForEach(MealSlot.inDayOrder, id: \.self) { Text($0.name).tag($0) }
                    }
                    Stepper("Portions: \(portions.formatted())", value: $portions, in: 0.5...10, step: 0.5)
                }

                Section("Recipes") {
                    ForEach(recipes.filter { typed.isEmpty || $0.title.localizedStandardContains(typed) }) { recipe in
                        Button(recipe.title) { save(recipe, title: recipe.title) }
                    }
                }
            }
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always),
                        prompt: "Find a recipe or type what you ate")
            .onSubmit(of: .search) {
                if !typed.isEmpty { logTyped() }
            }
            .navigationTitle("Log a meal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .alert("Add to your recipes too?", isPresented: Binding(
                get: { offeringToSave != nil }, set: { if !$0 { offeringToSave = nil } }
            ), presenting: offeringToSave) { title in
                Button("Add and log") { save(newRecipe(title), title: title) }
                Button("Just log it") { save(nil, title: title) }
            } message: { title in
                Text("Then the planner can suggest \(title) again. You can fill in the ingredients later.")
            }
        }
    }

    private func button(_ choice: Choice) -> some View {
        Button(choice.title) { save(choice.recipe, title: choice.title) }
    }

    /// A typed meal that is already a recipe is linked to it without asking.
    private func logTyped() {
        if let match = recipes.first(where: { $0.title.localizedCaseInsensitiveCompare(typed) == .orderedSame }) {
            save(match, title: match.title)
        } else {
            offeringToSave = typed
        }
    }

    private func newRecipe(_ title: String) -> RecipeRecord {
        var draft = RecipeDraft(title: title)
        draft.tags = RecipeTagger().suggestTags(for: draft)
        draft.tags.mealSlots.insert(slot)
        return RecipeStore(context: context).insert(draft)
    }

    private func save(_ recipe: RecipeRecord?, title: String) {
        PlanStore(context: context).log(day: day, slot: slot, recipe: recipe,
                                        title: title, portions: portions)
        router.notice = "Logged \(recipe?.title ?? title) for \(slot.name.lowercased())"
        dismiss()
    }
}
