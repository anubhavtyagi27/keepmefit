import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

struct CookingLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: CookingAttributes.self) { context in
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label(context.attributes.title, systemImage: "frying.pan")
                        .font(.headline)
                        .lineLimit(1)
                    Spacer()
                    Text("\(context.state.step)/\(context.state.stepCount)")
                        .foregroundStyle(.secondary)
                }
                Text(context.state.instruction)
                    .lineLimit(3)
                controls(context.state)
            }
            .padding()
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: "frying.pan")
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.attributes.title)
                        .font(.headline)
                        .lineLimit(1)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("\(context.state.step)/\(context.state.stepCount)")
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(context.state.instruction)
                            .font(.subheadline)
                            .lineLimit(3)
                        controls(context.state)
                    }
                }
            } compactLeading: {
                Image(systemName: "frying.pan")
            } compactTrailing: {
                status(context.state)
                    .frame(maxWidth: 52)
            } minimal: {
                status(context.state)
            }
        }
    }

    @ViewBuilder
    private func status(_ state: CookingAttributes.ContentState) -> some View {
        if let ends = state.timerEnds, ends > .now {
            Text(timerInterval: Date.now...ends, showsHours: false)
                .monospacedDigit()
        } else {
            Text("\(state.step)/\(state.stepCount)")
        }
    }

    private func controls(_ state: CookingAttributes.ContentState) -> some View {
        HStack {
            Button(intent: CookingStepIntent(offset: -1)) {
                Label("Back", systemImage: "chevron.left")
            }
            .disabled(state.step == 1)
            Button(intent: CookingStepIntent(offset: 1)) {
                Label("Next", systemImage: "chevron.right")
            }
            .disabled(state.step == state.stepCount)
            Spacer()
            if let ends = state.timerEnds, ends > .now {
                Text(timerInterval: Date.now...ends)
                    .font(.title3.monospacedDigit())
                    .multilineTextAlignment(.trailing)
            }
        }
    }
}
