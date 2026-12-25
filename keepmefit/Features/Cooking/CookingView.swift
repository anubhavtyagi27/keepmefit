import KeepMeFitCore
import SwiftUI

/// One step at a time, large enough to read from across the kitchen.
struct CookingView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(Cooking.self) private var cooking

    var body: some View {
        NavigationStack {
            Group {
                if let session = cooking.session {
                    content(session)
                } else {
                    ContentUnavailableView("Nothing cooking", systemImage: "frying.pan")
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Finish") {
                        Task { await cooking.finish() }
                        dismiss()
                    }
                }
            }
        }
        // The screen stays on while cooking.
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    private func content(_ session: Cooking.Session) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Step \(session.index + 1) of \(session.steps.count)")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                Text(session.steps[session.index])
                    .font(.title)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
        }
        .navigationTitle(session.title)
        .safeAreaBar(edge: .bottom) {
            GlassEffectContainer(spacing: 12) {
                VStack(spacing: 12) {
                    // Redraws when the time runs out, so that the button comes back.
                    TimelineView(.explicit([session.timerEnds ?? .distantPast])) { _ in
                        if let ends = session.timerEnds, ends > .now {
                            VStack(spacing: 0) {
                                if let step = session.timerStep, step != session.index + 1 {
                                    Text("Step \(step) timer")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Text(timerInterval: Date.now...ends)
                                    .font(.largeTitle.monospacedDigit())
                                    .multilineTextAlignment(.center)
                            }
                            .fixedSize()
                            .padding(.horizontal, 24)
                            .padding(.vertical, 8)
                            .glassEffect()
                        } else if let minutes = StepTimer.minutes(in: session.steps[session.index]) {
                            Button("Time \(minutes) min", systemImage: "timer") {
                                Task { await cooking.startTimer(minutes: minutes) }
                            }
                            .buttonStyle(.glass)
                        }
                    }
                    HStack(spacing: 12) {
                        Button("Back", systemImage: "chevron.left") { Task { await cooking.move(-1) } }
                            .buttonStyle(.glass)
                            .disabled(session.index == 0)
                        Button("Next step", systemImage: "chevron.right") { Task { await cooking.move(1) } }
                            .buttonStyle(.glassProminent)
                            .disabled(session.index == session.steps.count - 1)
                    }
                    .controlSize(.extraLarge)
                }
                .padding()
            }
        }
    }
}
