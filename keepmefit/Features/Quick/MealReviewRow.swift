import KeepMeFitCore
import SwiftData
import SwiftUI

/// A planned meal waiting for an answer.
struct MealReviewRow: View {
    @Environment(\.modelContext) private var context
    let entry: PlanEntry
    let title: String
    let onSomethingElse: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
            Text("\(entry.day.date().formatted(.dateTime.weekday(.wide))) \(entry.slot.name.lowercased())")
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack {
                Button("Ate it") { PlanStore(context: context).confirmEaten(entry) }
                    .buttonStyle(.borderedProminent)
                Button("Skipped") { PlanStore(context: context).skip(entry) }
                Button("Something else", action: onSomethingElse)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
    }
}
