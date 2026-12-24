import AppIntents
import SwiftUI
import WidgetKit

/// Buttons for Control Center, the Lock Screen and the Action button.
struct LogControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "control.log") {
            ControlWidgetButton(action: OpenScreenIntent(screen: .log)) {
                Label("Log a meal", systemImage: "fork.knife.circle")
            }
        }
        .displayName("Log a meal")
    }
}

struct CheckInControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "control.review") {
            ControlWidgetButton(action: OpenScreenIntent(screen: .review)) {
                Label("Check in", systemImage: "checkmark.circle")
            }
        }
        .displayName("Meal check-in")
    }
}

struct ShoppingControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "control.shopping") {
            ControlWidgetButton(action: OpenScreenIntent(screen: .shopping)) {
                Label("Shopping list", systemImage: "basket")
            }
        }
        .displayName("Shopping list")
    }
}
