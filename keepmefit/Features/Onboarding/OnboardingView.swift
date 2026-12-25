import KeepMeFitCore
import SwiftUI

/// Shown once. It sets what the planner needs to make sensible first suggestions.
struct OnboardingView: View {
    let onDone: () -> Void
    @State private var settings = Preferences.planner
    @AppStorage(Preferences.plannerKey) private var settingsData = Data()
    @AppStorage(Reminders.key) private var reminderData = Data()
    @State private var wantsReminders = true

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        Label("Keep your recipes", systemImage: "book")
                        Label("Plan the week's cooking", systemImage: "calendar")
                        Label("Log meals by confirming the plan", systemImage: "checkmark.circle")
                        Label("Shop for what you lack", systemImage: "basket")
                    }
                    .padding(.vertical, 8)
                }
                Section("What do you eat?") {
                    ForEach(Diet.allCases, id: \.self) { diet in
                        Toggle(diet.name, isOn: membership(diet, in: $settings.diets))
                    }
                }
                Section("Which meals should be planned?") {
                    ForEach(MealSlot.inDayOrder, id: \.self) { slot in
                        Toggle(slot.name, isOn: membership(slot, in: $settings.slots))
                    }
                }
                Section("How long can you cook on a weekday?") {
                    Picker("Time limit", selection: $settings.weekdayMinutesLimit) {
                        Text("No limit").tag(Int?.none)
                        ForEach([15, 30, 45, 60, 90], id: \.self) { Text("\($0) min").tag(Int?.some($0)) }
                    }
                }
                Section {
                    Toggle("Remind me to plan and log", isOn: $wantsReminders)
                } footer: {
                    Text("Only when there is something to do. Change the times in Settings.")
                }
                Section {
                    Text("Meal suggestions and nutrition figures are a guide, not medical or dietary advice.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Welcome to KeepMeFit")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Start") {
                        settingsData = Preferences.data(for: settings)
                        if wantsReminders { turnOnReminders() }
                        onDone()
                    }
                    .disabled(settings.diets.isEmpty || settings.slots.isEmpty)
                }
            }
        }
    }

    private func turnOnReminders() {
        Task {
            guard await Reminders.requestPermission() else { return }
            var reminders = Reminders.settings
            reminders.isOn = true
            reminderData = Reminders.data(for: reminders)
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
