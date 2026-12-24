import KeepMeFitCore
import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(Preferences.plannerKey) private var settingsData = Data()
    @AppStorage(Preferences.healthKey) private var writesToHealth = false

    private var settings: Binding<PlannerSettings> {
        Binding(
            get: { Preferences.planner(from: settingsData) },
            set: { settingsData = Preferences.data(for: $0) }
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Meals to plan") {
                    ForEach(MealSlot.inDayOrder, id: \.self) { slot in
                        Toggle(slot.name, isOn: membership(slot, in: settings.slots))
                    }
                }
                Section {
                    ForEach(Diet.allCases, id: \.self) { diet in
                        Toggle(diet.name, isOn: membership(diet, in: settings.diets))
                    }
                } header: {
                    Text("Diets to plan")
                } footer: {
                    Text("If any is off, recipes with no diet set are left out too.")
                }
                Section("Cooking") {
                    Stepper("Servings per meal: \(settings.wrappedValue.servingsPerMeal)",
                            value: settings.servingsPerMeal, in: 1...10)
                    Picker("Weekday time limit", selection: settings.weekdayMinutesLimit) {
                        Text("None").tag(Int?.none)
                        ForEach([15, 30, 45, 60, 90], id: \.self) { Text("\($0) min").tag(Int?.some($0)) }
                    }
                    Toggle("Plan leftovers for lunch", isOn: settings.usesLeftovers)
                }
                RemindersSection()
                AccountSection()
                if HealthLogger.isAvailable {
                    Section {
                        Toggle("Write meals to Apple Health", isOn: $writesToHealth)
                    } footer: {
                        Text("Only meals from recipes with nutrition values are written.")
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onChange(of: writesToHealth) {
                guard writesToHealth else { return }
                Task {
                    if await HealthLogger.requestAccess() == false { writesToHealth = false }
                }
            }
        }
    }

    private func membership<Value: Hashable>(_ value: Value, in set: Binding<Set<Value>>) -> Binding<Bool> {
        Binding(
            get: { set.wrappedValue.contains(value) },
            set: { isOn in
                if isOn { set.wrappedValue.insert(value) } else { set.wrappedValue.remove(value) }
            }
        )
    }
}
