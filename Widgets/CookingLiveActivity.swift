import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

struct CookingLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: CookingAttributes.self) { context in
            // The Lock Screen stops at 160 points, so keep the chrome small enough for the step to wrap.
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Label(context.attributes.title, systemImage: "frying.pan")
                        .font(.headline)
                        .lineLimit(1)
                    Spacer()
                    Text("\(context.state.step)/\(context.state.stepCount)")
                        .foregroundStyle(.secondary)
                }
                Text(context.state.instruction)
                    .font(.subheadline)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
                controls(context.state, isStale: context.isStale)
            }
            .padding(.horizontal)
            .padding(.vertical, 12)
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
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                        controls(context.state, isStale: context.isStale)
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

    private func controls(_ state: CookingAttributes.ContentState, isStale: Bool) -> some View {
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
            if let ends = state.timerEnds {
                if isStale || ends <= .now {
                    Text("Time is up").font(.headline)
                } else {
                    Text(timerInterval: Date.now...ends)
                        .font(.title3.monospacedDigit())
                        .multilineTextAlignment(.trailing)
                }
            }
        }
        .controlSize(.small)
        .tint(.green)
    }
}
