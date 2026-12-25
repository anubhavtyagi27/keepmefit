import KeepMeFitCore
import SwiftData
import SwiftUI

/// What to cook today, and the past meals still waiting for a yes or no.
struct TodayView: View {
    @Environment(Cooking.self) private var cooking
    @State private var isCooking = false
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(AppRouter.self) private var router
    @Query private var entries: [PlanEntry]
    @Query private var meals: [MealLog]
    @Query private var recipes: [RecipeRecord]
    @Query private var pantry: [PantryItem]
    @AppStorage(Preferences.plannerKey) private var settingsData = Data()

    @State private var now = Date.now
    @State private var logging: LogTarget?
    @State private var isShowingSettings = false

    private var today: Day { Day(now) }
    private var hour: Int { Calendar.current.component(.hour, from: now) }
    private var settings: PlannerSettings { Preferences.planner(from: settingsData) }
    private var store: PlanStore { PlanStore(context: context) }

    private var recipesByID: [UUID: RecipeRecord] {
        Dictionary(recipes.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    /// Planned meals from the past week that have probably happened.
    private var toReview: [PlanEntry] {
        entries.filter {
            $0.status == .planned && $0.day <= today && $0.day.number >= today.number - 7
                && $0.slot.isOver(on: $0.day, today: today, hour: hour)
                && recipesByID[$0.recipeID] != nil
        }
        .sorted { ($0.dayNumber, $0.slot.order) < ($1.dayNumber, $1.slot.order) }
    }

    private var slotsToday: [MealSlot] {
        MealSlot.inDayOrder.filter { slot in
            settings.slots.contains(slot)
                || entries.contains { $0.day == today && $0.slot == slot && $0.status != .swappedOut }
                || meals.contains { $0.day == today && $0.slot == slot }
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if let session = cooking.session {
                    Button("Continue cooking \(session.title), step \(session.index + 1) of \(session.steps.count)",
                           systemImage: "frying.pan") {
                        isCooking = true
                    }
                }
                let earlier = toReview.count { $0.day < today }
                if earlier > 0 {
                    Button("\(earlier) earlier \(earlier == 1 ? "meal" : "meals") to confirm",
                           systemImage: "clock.arrow.circlepath") {
                        router.screen = .review
                    }
                }
                if recipes.isEmpty {
                    Section {
                        Button("Add or import your recipes", systemImage: "square.and.arrow.down") {
                            router.page = .recipes
                        }
                    } footer: {
                        Text("Planning starts from your own recipes. A Mela export brings them all at once.")
                    }
                } else if !entries.contains(where: { $0.status == .planned && $0.day >= today }) {
                    Section {
                        Button("Plan this week", systemImage: "wand.and.stars") {
                            router.screen = AppRouter.weekToPlan(today: today)
                        }
                    }
                }

                ForEach(slotsToday, id: \.self) { slot in
                    Section(slot.name) { slotRows(slot) }
                }

                if !toReview.isEmpty {
                    Section("Did you eat these?") {
                        ForEach(toReview) { entry in
                            MealReviewRow(entry: entry, title: recipesByID[entry.recipeID]?.title ?? "") {
                                logging = LogTarget(day: entry.day, slot: entry.slot)
                            }
                        }
                        if toReview.count > 1 {
                            Button("Ate all as planned", systemImage: "checkmark.circle") {
                                store.confirmAll(toReview)
                            }
                        }
                    }
                }

                balanceSection
            }
            .fullScreenCover(isPresented: $isCooking) { CookingView() }
            .navigationTitle("Today")
            .navigationDestination(for: RecipeRecord.self) { RecipeDetailView(recipe: $0) }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Settings", systemImage: "gearshape") { isShowingSettings = true }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Log a meal", systemImage: "plus") {
                        logging = LogTarget(day: today, slot: .current(at: now))
                    }
                }
            }
            .sheet(item: $logging) { LogMealView(target: $0) }
            .sheet(isPresented: $isShowingSettings) { SettingsView() }
            .onChange(of: scenePhase) { now = .now }
            .onAppear { now = .now }
        }
    }

    @ViewBuilder
    private func slotRows(_ slot: MealSlot) -> some View {
        let logged = meals.filter { $0.day == today && $0.slot == slot }
        let planned = entries.filter { $0.day == today && $0.slot == slot && $0.status == .planned }

        ForEach(logged) { meal in
            Label(meal.title, systemImage: "checkmark.circle.fill")
                .swipeActions {
                    Button("Undo", role: .destructive) { store.delete(meal) }
                }
        }
        ForEach(planned) { entry in
            if let recipe = recipesByID[entry.recipeID] {
                NavigationLink(value: recipe) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(recipe.title)
                        Text(cookingNote(recipe, entry))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .swipeActions(edge: .leading) {
                    Button("Ate it") { store.confirmEaten(entry) }
                        .tint(.green)
                }
            }
        }
        if logged.isEmpty && planned.isEmpty {
            Button("Nothing planned. Log what you ate") {
                logging = LogTarget(day: today, slot: slot)
            }
            .foregroundStyle(.secondary)
        }
    }

    private func cookingNote(_ recipe: RecipeRecord, _ entry: PlanEntry) -> String {
        if entry.isLeftover { return "Leftovers" }
        var parts: [String] = []
        if let minutes = recipe.totalMinutes { parts.append("\(minutes) min") }
        let atHome = Set(pantry.map(\.state).filter { Reorder.isAtHome($0, today: today) }.map(\.key))
        let missing = IngredientName.keys(for: recipe.ingredients)
            .subtracting(IngredientName.staples).subtracting(atHome)
        if !missing.isEmpty { parts.append("\(missing.count) \(missing.count == 1 ? "ingredient" : "ingredients") not in pantry") }
        return parts.isEmpty ? "Ready to cook" : parts.joined(separator: " · ")
    }

    @ViewBuilder
    private var balanceSection: some View {
        let week = meals.filter { $0.dayNumber > today.number - 7 && $0.day <= today }
        let balance = WeekBalance(meals: week.map { ($0.mainProtein, $0.portions, $0.nutrition) })
        if balance.meals > 0 {
            Section("Last 7 days") {
                LabeledContent("Meals logged", value: "\(balance.meals)")
                ForEach(balance.proteins.sorted { $0.value > $1.value }, id: \.key) { protein, count in
                    LabeledContent(protein.name, value: "\(count)")
                }
                if let calories = balance.averageCalories {
                    LabeledContent("Calories per meal", value: "\(Int(calories))")
                }
                if let protein = balance.averageProtein {
                    LabeledContent("Protein per meal", value: "\(Int(protein)) g")
                }
                if balance.averageCalories != nil, balance.measuredMeals < balance.meals {
                    Text(balance.measuredMeals == 1
                     ? "Averages cover the 1 meal with published nutrition."
                     : "Averages cover the \(balance.measuredMeals) meals with published nutrition.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}
