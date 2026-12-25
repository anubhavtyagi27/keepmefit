import KeepMeFitCore
import SwiftData
import SwiftUI

/// When to be reminded to plan and to log.
struct RemindersSection: View {
    @Environment(\.modelContext) private var context
    @AppStorage(Reminders.key) private var data = Data()
    @State private var isDenied = false

    private var settings: Binding<ReminderSettings> {
        Binding(get: { Reminders.settings(from: data) }, set: { data = Reminders.data(for: $0) })
    }

    var body: some View {
        Section {
            Toggle("Reminders", isOn: Binding(
                get: { settings.wrappedValue.isOn },
                set: { isOn in
                    guard isOn else {
                        settings.wrappedValue.isOn = false
                        return
                    }
                    Task {
                        let allowed = await Reminders.requestPermission()
                        settings.wrappedValue.isOn = allowed
                        isDenied = !allowed
                    }
                }))
            if settings.wrappedValue.isOn {
                Toggle("Morning menu", isOn: settings.showsMorning)
                if settings.wrappedValue.showsMorning {
                    time("Morning", settings.morningMinute)
                }
                time("Evening check-in", settings.reviewMinute)
                Picker("Plan the week on", selection: settings.planWeekday) {
                    ForEach(1...7, id: \.self) { Text(Calendar.current.weekdaySymbols[$0 - 1]).tag($0) }
                }
                time("Planning time", settings.planMinute)
            }
        } header: {
            Text("Reminders")
        } footer: {
            if isDenied {
                Text("Allow notifications for KeepMeFit in the Settings app first.")
            }
        }
        .onChange(of: data) { Reminders.reschedule(context) }
    }

    private func time(_ label: String, _ minute: Binding<Int>) -> some View {
        DatePicker(label, selection: Binding(
            get: {
                Calendar.current.date(bySettingHour: minute.wrappedValue / 60, minute: minute.wrappedValue % 60,
                                      second: 0, of: .now) ?? .now
            },
            set: {
                let parts = Calendar.current.dateComponents([.hour, .minute], from: $0)
                minute.wrappedValue = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
            }), displayedComponents: .hourAndMinute)
    }
}
