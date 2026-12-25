import KeepMeFitCore
import SwiftData
import SwiftUI

struct WeekView: View {
    @Environment(\.modelContext) private var context
    @Query private var entries: [PlanEntry]
    @Query private var meals: [MealLog]
    @Query private var recipes: [RecipeRecord]
    @AppStorage(Preferences.plannerKey) private var settingsData = Data()

    @Environment(\.dismiss) private var dismiss
    @State private var offset: Int
    /// Shown as a sheet from a reminder or a link: fills the week straight away.
    private let isPlanning: Bool
    @State private var picking: LogTarget?
    @State private var isConfirmingReplan = false

    init(initialOffset: Int = 0, isPlanning: Bool = false) {
        _offset = State(initialValue: initialOffset)
        self.isPlanning = isPlanning
    }

    private var today: Day { Day(.now) }
    private var week: [Day] { today.advanced(by: offset * 7).week }
    private var store: PlanStore { PlanStore(context: context) }

    private var recipesByID: [UUID: RecipeRecord] {
        Dictionary(recipes.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
            List {
                Section {
                    HStack {
                        Button("Previous week", systemImage: "chevron.left") { offset -= 1 }
                        Spacer()
                        Text(title).font(.headline)
                        Spacer()
                        Button("Next week", systemImage: "chevron.right") { offset += 1 }
                    }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.borderless)

                    if week.last! >= today {
                        Button("Fill empty slots", systemImage: "wand.and.stars") { store.fill(week) }
                        Button("Re-plan unlocked meals", systemImage: "arrow.clockwise") {
                            isConfirmingReplan = true
                        }
                        .confirmationDialog("Replace every unlocked meal still to come this week?",
                                            isPresented: $isConfirmingReplan, titleVisibility: .visible) {
                            Button("Re-plan") { store.replan(week) }
                        }
                    }
                } footer: {
                    if recipes.isEmpty {
                        Text("Add or import recipes first. The planner fills slots from your library.")
                    }
                }

                ForEach(week, id: \.self) { day in
                    Section {
                        ForEach(slots(on: day), id: \.self) { slot in
                            slotRow(day, slot)
                        }
                    } header: {
                        Text(day.date().formatted(.dateTime.weekday(.wide).day().month()))
                            .foregroundStyle(day == today ? Color.accentColor : .secondary)
                    }
                    .id(day)
                }
            }
            // Days already gone are above; open at today.
            .task(id: offset) {
                guard week.contains(today), today != week.first else { return }
                proxy.scrollTo(today, anchor: .top)
            }
            .navigationTitle("Week")
            .navigationDestination(for: RecipeRecord.self) { RecipeDetailView(recipe: $0) }
            .sheet(item: $picking) { RecipePicker(target: $0) }
            .toolbar {
                if isPlanning {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                    }
                }
            }
            .onAppear {
                if isPlanning { store.fill(week) }
            }
            }
        }
    }

    private var title: String {
        switch offset {
        case 0: "This week"
        case 1: "Next week"
        case -1: "Last week"
        default: week[0].date().formatted(.dateTime.day().month())
        }
    }

    private func slots(on day: Day) -> [MealSlot] {
        let wanted = Preferences.planner(from: settingsData).slots
        return MealSlot.inDayOrder.filter { slot in
            wanted.contains(slot)
                || entries.contains { $0.day == day && $0.slot == slot && $0.status == .planned }
                || meals.contains { $0.day == day && $0.slot == slot }
        }
    }

    @ViewBuilder
    private func slotRow(_ day: Day, _ slot: MealSlot) -> some View {
        let logged = meals.filter { $0.day == day && $0.slot == slot }
        let entry = entries.first { $0.day == day && $0.slot == slot && $0.status == .planned }

        if !logged.isEmpty {
            // A slot can hold several dishes, so say which are still to be eaten.
            let pending = entries.filter { $0.day == day && $0.slot == slot && $0.status == .planned }
                .compactMap { entry in recipesByID[entry.recipeID].map { (entry: entry, title: $0.title) } }
            Menu {
                if slot.isOver(on: day, today: today, hour: Calendar.current.component(.hour, from: .now)) {
                    ForEach(pending, id: \.entry.id) { item in
                        Button("Ate \(item.title)", systemImage: "checkmark") { store.confirmEaten(item.entry) }
                    }
                }
                ForEach(logged) { meal in
                    Button("Undo \(meal.title)", systemImage: "arrow.uturn.backward", role: .destructive) {
                        store.delete(meal)
                    }
                }
            } label: {
                let eaten = logged.map(\.title).joined(separator: ", ")
                let left = pending.map(\.title).joined(separator: ", ")
                row(slot, text: left.isEmpty ? eaten : "\(eaten)\nStill planned: \(left)",
                    symbol: "checkmark.circle.fill")
            }
            .tint(.primary)
        } else if let entry, let recipe = recipesByID[entry.recipeID] {
            Menu {
                if slot.isOver(on: day, today: today, hour: Calendar.current.component(.hour, from: .now)) {
                    Button("Ate it", systemImage: "checkmark") { store.confirmEaten(entry) }
                    Button("Skipped", systemImage: "forward") { store.skip(entry) }
                }
                Button("Change recipe", systemImage: "arrow.left.arrow.right") {
                    picking = LogTarget(day: day, slot: slot)
                }
                Button(entry.isLocked ? "Unlock" : "Lock",
                       systemImage: entry.isLocked ? "lock.open" : "lock") {
                    store.toggleLock(entry)
                }
                Button("Clear", systemImage: "trash", role: .destructive) { store.clear(entry) }
            } label: {
                row(slot, text: entry.isLeftover ? "\(recipe.title) (leftovers)" : recipe.title,
                    symbol: entry.isLocked ? "lock.fill" : nil)
            }
            .tint(.primary)
        } else {
            if day < today {
                row(slot, text: "Nothing logged", symbol: nil)
                    .foregroundStyle(.tertiary)
            } else {
                Button {
                    picking = LogTarget(day: day, slot: slot)
                } label: {
                    row(slot, text: "Add", symbol: "plus")
                }
                .tint(.secondary)
            }
        }
    }

    private func row(_ slot: MealSlot, text: String, symbol: String?) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(slot.name)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 72, alignment: .leading)
            Text(text)
                .multilineTextAlignment(.leading)
            Spacer()
            if let symbol {
                Image(systemName: symbol).foregroundStyle(.secondary)
            }
        }
    }
}
