import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

@main
struct LiftStateWidgets: WidgetBundle {
    var body: some Widget { WorkoutLiveActivity() }
}

struct WorkoutLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WorkoutActivityAttributes.self) { context in
            LockScreenWorkoutView(context: context)
                .activityBackgroundTint(Color.black.opacity(0.88))
                .activitySystemActionForegroundColor(.red)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { phaseLabel(context.state) }
                DynamicIslandExpandedRegion(.trailing) { timer(context.state) }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.state.exerciseName).font(.headline)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text("Set \(context.state.setNumber)/\(context.state.totalSets) · \(context.state.prescription)")
                }
            } compactLeading: {
                Image(systemName: context.state.phase == .resting ? "timer" : "dumbbell.fill")
            } compactTrailing: {
                timer(context.state)
            } minimal: {
                Image(systemName: "dumbbell.fill")
            }
            .keylineTint(context.state.phase == .resting ? .green : .red)
        }
    }
}

private struct LockScreenWorkoutView: View {
    let context: ActivityViewContext<WorkoutActivityAttributes>
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(context.attributes.dayName.uppercased()).font(.caption.bold()).foregroundStyle(.secondary)
                Spacer()
                timer(context.state)
            }
            Text(context.state.phase == .resting ? "REST" : context.state.exerciseName)
                .font(.title2.bold())
            if context.state.phase != .resting {
                Text("Set \(context.state.setNumber) of \(context.state.totalSets) · \(context.state.prescription)")
            }
            if let next = context.state.nextName {
                Text("Next: \(next)" + (context.state.nextPrescription.map { " · \($0)" } ?? ""))
                    .font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
            }
            if context.state.phase == .resting {
                HStack(spacing: 10) {
                    Button(intent: SkipRestIntent(sessionID: context.attributes.sessionID)) {
                        Label("Skip", systemImage: "forward.fill")
                    }
                    Button(intent: AddRestTimeIntent(sessionID: context.attributes.sessionID)) {
                        Label("+30 sec", systemImage: "plus")
                    }
                    .tint(.green)
                }
                .buttonStyle(.bordered)
            } else {
                Button(intent: CompleteSetIntent(sessionID: context.attributes.sessionID)) {
                    Label("Complete Set", systemImage: "checkmark.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
            }
        }.padding()
    }
}

@ViewBuilder private func phaseLabel(_ state: WorkoutActivityAttributes.ContentState) -> some View {
    Text(state.phase == .resting ? "REST" : "SET \(state.setNumber)").font(.caption.bold())
}

@ViewBuilder private func timer(_ state: WorkoutActivityAttributes.ContentState) -> some View {
    if let end = state.timerEndDate {
        Text(timerInterval: Date.now...end, countsDown: true).monospacedDigit().foregroundStyle(.orange)
    } else {
        Image(systemName: "dumbbell.fill").foregroundStyle(.red)
    }
}
