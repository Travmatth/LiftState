import SwiftUI

struct WatchRootView: View {
    @Environment(WatchWorkoutModel.self) private var model

    var body: some View {
        if let snapshot = model.snapshot {
            TabView {
                WorkoutPage(snapshot: snapshot)
                TimerControlsPage(snapshot: snapshot)
                OverviewPage(snapshot: snapshot)
            }
            .tabViewStyle(.verticalPage)
        } else {
            VStack(spacing: 10) {
                Image(systemName: "figure.strengthtraining.traditional").font(.largeTitle)
                Text("LiftState").font(.headline)
                Text("Start a workout on iPhone").font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
        }
    }
}

private struct WorkoutPage: View {
    @Environment(WatchWorkoutModel.self) private var model
    let snapshot: SessionSnapshot

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            Button { model.command(snapshot.phase == .resting ? "skip" : "complete") } label: {
                VStack(spacing: 5) {
                    if snapshot.phase == .resting {
                        Text("REST").font(.headline).foregroundStyle(.green)
                        if let end = snapshot.timerEndDate {
                            Text(timer(end)).font(.system(size: 40, weight: .bold, design: .rounded)).monospacedDigit()
                        }
                    } else {
                        Text(model.currentExercise?.name ?? "Workout")
                            .font(.headline).foregroundStyle(.red).lineLimit(2).minimumScaleFactor(0.7)
                        Text("\(snapshot.currentRound) / \(currentBlock?.rounds ?? 0)")
                            .font(.title3).foregroundStyle(.secondary)
                        Text(model.currentExercise?.prescription ?? "")
                            .font(.title2.bold()).minimumScaleFactor(0.7)
                    }
                    Divider()
                    Text(snapshot.phase == .resting ? "TAP TO SKIP" : "TAP TO COMPLETE")
                        .font(.caption2.bold()).foregroundStyle(.secondary)
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
            }.buttonStyle(.plain)
        }
    }

    private var currentBlock: ExerciseBlock? {
        snapshot.day.blocks.indices.contains(snapshot.currentBlockIndex) ? snapshot.day.blocks[snapshot.currentBlockIndex] : nil
    }
    private func timer(_ end: Date) -> String {
        let seconds = max(0, Int(end.timeIntervalSinceNow.rounded(.up)))
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}

private struct TimerControlsPage: View {
    @Environment(WatchWorkoutModel.self) private var model
    let snapshot: SessionSnapshot
    var body: some View {
        VStack {
            Text("Timer").font(.headline)
            Button("+30 sec") { model.command("add30") }.tint(.green)
            Button("Skip") { model.command("skip") }.tint(.red)
        }
    }
}

private struct OverviewPage: View {
    let snapshot: SessionSnapshot
    var body: some View {
        List {
            Text(snapshot.day.name).font(.headline)
            ForEach(Array(snapshot.day.blocks.enumerated()), id: \.element.id) { index, block in
                HStack {
                    Image(systemName: index < snapshot.currentBlockIndex ? "checkmark.circle.fill" : "circle")
                    Text(block.exercises.map(\.name).joined(separator: " + ")).lineLimit(2)
                }
            }
        }
    }
}
