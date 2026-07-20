import SwiftUI

struct WatchRootView: View {
    @Environment(WatchWorkoutModel.self) private var model
    @State private var selectedPage = 0

    var body: some View {
        if let snapshot = model.snapshot {
            TabView(selection: $selectedPage) {
                WorkoutPage(snapshot: snapshot).tag(0)
                TimerControlsPage(snapshot: snapshot).tag(1)
                OverviewPage(snapshot: snapshot).tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .automatic))
        } else {
            VStack(spacing: 8) {
                Image(systemName: "figure.strengthtraining.traditional")
                    .font(.largeTitle)
                    .foregroundStyle(.red)
                Text("LiftState").font(.headline)
                Text("Start a workout on iPhone")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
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
                Group {
                    if snapshot.phase == .resting { restContent }
                    else if model.currentExercise?.duration != nil { timedExerciseContent }
                    else { exerciseContent }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private var exerciseContent: some View {
        VStack(spacing: 2) {
            Text(model.currentExercise?.name ?? "Workout")
                .font(.subheadline.bold())
                .foregroundStyle(.red)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, alignment: .leading)

            Text("\(snapshot.currentRound) / \(model.currentBlock?.rounds ?? 0)")
                .font(.system(size: 38, weight: .semibold, design: .rounded))
                .monospacedDigit()
            Text(model.currentExercise?.prescription ?? "")
                .font(.headline)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Spacer(minLength: 5)
            nextCard
            actionHint("Tap to complete", color: .red)
        }
        .padding(.horizontal, 4)
        .padding(.bottom, 8)
    }

    private var restContent: some View {
        VStack(spacing: 2) {
            Text("REST")
                .font(.subheadline.bold())
                .foregroundStyle(.green)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let end = snapshot.timerEndDate {
                Text(timer(end))
                    .font(.system(size: 42, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.green)
            }
            Spacer(minLength: 5)
            nextCard
            actionHint("Tap to skip rest", color: .green)
        }
        .padding(.horizontal, 4)
        .padding(.bottom, 8)
    }

    private var timedExerciseContent: some View {
        VStack(spacing: 2) {
            Text(model.currentExercise?.name ?? "TIMED STRETCH")
                .font(.subheadline.bold())
                .foregroundStyle(.green)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let end = snapshot.timerEndDate {
                Text(timer(end))
                    .font(.system(size: 42, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.green)
            }
            if let exercise = model.currentExercise, exercise.targetWeight > 0 {
                Text("\(exercise.targetWeight.formatted()) lb" + (exercise.isPerSide ? " · per side" : ""))
                    .font(.caption.bold())
            } else if model.currentExercise?.isPerSide == true {
                Text("Per side").font(.caption.bold())
            }
            Spacer(minLength: 5)
            nextCard
            actionHint("Tap to complete", color: .green)
        }
        .padding(.horizontal, 4)
        .padding(.bottom, 8)
    }

    private var nextCard: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("UP NEXT")
                .font(.system(size: 8, weight: .bold))
                .foregroundStyle(.secondary)
            if let next = model.nextExercise {
                Text(next.name).font(.subheadline.bold()).lineLimit(1)
                Text(next.prescription).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            } else {
                Text("Workout complete").font(.subheadline.bold())
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 11))
    }

    private func actionHint(_ title: String, color: Color) -> some View {
        Label(title, systemImage: "checkmark.circle.fill")
            .font(.system(size: 9, weight: .bold))
            .foregroundStyle(color)
            .frame(maxWidth: .infinity)
            .padding(.top, 3)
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
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            VStack(spacing: 3) {
                Text(snapshot.phase == .resting ? "REST" : "TIMER")
                    .font(.caption.bold())
                    .foregroundStyle(snapshot.phase == .resting ? .green : .secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Text(timeText)
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(snapshot.phase == .resting ? .green : .primary)

                if let next = model.nextExercise {
                    Text("Up next").font(.caption2).foregroundStyle(.secondary)
                    Text(next.name).font(.caption.bold()).lineLimit(1)
                }

                Spacer(minLength: 4)
                HStack(spacing: 6) {
                    controlButton("Skip", icon: "forward.fill", color: .red) { model.command("skip") }
                    controlButton("+30s", icon: "plus", color: .green) { model.command("add30") }
                }
            }
            .padding(.horizontal, 4)
            .padding(.bottom, 8)
        }
    }

    private var timeText: String {
        guard let end = snapshot.timerEndDate else { return "0:00" }
        let seconds = max(0, Int(end.timeIntervalSinceNow.rounded(.up)))
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }

    private func controlButton(_ title: String, icon: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Image(systemName: icon).font(.headline)
                Text(title).font(.system(size: 9, weight: .semibold))
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .tint(color)
    }
}

private struct OverviewPage: View {
    let snapshot: SessionSnapshot

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                Text(snapshot.day.name)
                    .font(.caption.bold())
                    .foregroundStyle(.green)
                    .lineLimit(1)

                if let block = currentBlock {
                    Text("Block \(snapshot.currentBlockIndex + 1) · \(block.displayName)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text("Round \(snapshot.currentRound) of \(block.rounds)")
                        .font(.caption2)

                    Divider()
                    ForEach(Array(block.exercises.enumerated()), id: \.element.id) { index, exercise in
                        HStack(spacing: 6) {
                            Text(block.kind == .superset ? "A\(index + 1)" : "\(index + 1)")
                                .font(.caption2.bold())
                                .foregroundStyle(.green)
                                .frame(width: 20, alignment: .leading)
                            Text(exercise.name).font(.caption).lineLimit(1)
                            Spacer(minLength: 2)
                            if isComplete(exercise) {
                                Image(systemName: "checkmark").font(.caption2.bold()).foregroundStyle(.green)
                            }
                        }
                    }

                    if block.restSeconds > 0 {
                        HStack {
                            Image(systemName: "timer").font(.caption2).foregroundStyle(.green)
                            Text("Rest").font(.caption)
                            Spacer()
                            Text(snapshot.phase == .resting ? remainingTime : restDuration(block.restSeconds))
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.green)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 4)
            .padding(.bottom, 8)
        }
    }

    private var currentBlock: ExerciseBlock? {
        snapshot.day.blocks.indices.contains(snapshot.currentBlockIndex) ? snapshot.day.blocks[snapshot.currentBlockIndex] : nil
    }

    private func isComplete(_ exercise: Exercise) -> Bool {
        snapshot.completedSets.contains { $0.exerciseID == exercise.id && $0.round == snapshot.currentRound }
    }

    private var remainingTime: String {
        guard let end = snapshot.timerEndDate else { return "0:00" }
        return restDuration(max(0, end.timeIntervalSinceNow))
    }

    private func restDuration(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded(.up)))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
