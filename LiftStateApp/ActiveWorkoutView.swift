import SwiftUI

struct ActiveWorkoutView: View {
    @Environment(AppStore.self) private var store
    @Bindable var session: WorkoutSession
    @State private var showingFinish = false
    @State private var showingDiscard = false
    @State private var showingWeightEditor = false
    @State private var weightDraft = ""
    @State private var page = 0
    @AppStorage("addTimeSeconds") private var addTimeSeconds = 30

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 1)) { _ in
                Group {
                    if session.snapshot.phase == .completed { completionView }
                    else if page == 1 { sessionHistoryView }
                    else if isTimedExercise { timedExerciseView }
                    else if page == 2 || session.snapshot.phase == .resting { restView }
                    else { exerciseView }
                }
                .padding(16)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(LiftTheme.background)
                .onChange(of: Int(session.remainingTime)) { _, remaining in
                    if remaining == 0, session.snapshot.timerEndDate != nil { session.timerDidExpire() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if session.snapshot.phase != .completed {
                    HStack {
                        workoutTab("Overview", icon: "rectangle.3.group", page: 0)
                        workoutTab("History", icon: "clock.arrow.circlepath", page: 1)
                        workoutTab("Timer", icon: "timer", page: 2)
                    }.padding(.horizontal, 22).padding(.vertical, 8).background(.ultraThinMaterial)
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("End", role: .destructive) { showingFinish = true }
                }
                ToolbarItem(placement: .principal) { Text(session.snapshot.day.name).font(.subheadline).foregroundStyle(.secondary) }
            }
            .confirmationDialog("End this workout?", isPresented: $showingFinish) {
                Button("Finish and Save") { session.finishEarly(); store.completeSession() }
                Button("Quit Without Saving", role: .destructive) { store.discardSession() }
                Button("Keep Working", role: .cancel) {}
            }
            .confirmationDialog("Discard this workout?", isPresented: $showingDiscard, titleVisibility: .visible) {
                Button("Discard Workout", role: .destructive) { store.discardSession() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Completed sets and workout progress will not be saved.")
            }
            .alert("Set Today's Weight", isPresented: $showingWeightEditor) {
                TextField("Weight", text: $weightDraft)
                    .keyboardType(.decimalPad)
                Button("Cancel", role: .cancel) {}
                Button("Save") {
                    let normalized = weightDraft.replacingOccurrences(of: ",", with: ".")
                    if let weight = Double(normalized), weight >= 0 {
                        session.setCurrentWeight(weight)
                    }
                }
            } message: {
                Text("This changes the active workout only. Tap the weight whenever you need to adjust it.")
            }
        }
    }

    private var exerciseView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(progressLabel).font(.caption.bold()).foregroundStyle(LiftTheme.red)
                LiftCard {
                    HStack {
                        Text(exerciseCode).font(.caption.bold()).foregroundStyle(LiftTheme.red)
                            .padding(.horizontal, 7).padding(.vertical, 3).background(LiftTheme.red.opacity(0.16), in: RoundedRectangle(cornerRadius: 5))
                        Spacer(); Image(systemName: "ellipsis.vertical").foregroundStyle(.secondary)
                    }
                    Text(session.currentExercise?.name ?? "Exercise").font(.largeTitle.bold()).padding(.top, 5)
                    Text("Set \(session.snapshot.currentRound) of \(session.currentBlock?.rounds ?? 0)").foregroundStyle(.secondary)
                    Text(session.currentExercise?.prescription ?? "")
                        .font(.system(size: 40, weight: .semibold, design: .rounded)).padding(.vertical, 6)
                    weightControls
                    if let previous = previousResult {
                        Text("Last time: \(previous.weight.formatted()) lb × \(previous.actualReps)")
                            .font(.subheadline).foregroundStyle(.secondary)
                        if let progression = previous.progression {
                            Label("Last note: \(progression.title)", systemImage: progression.systemImage)
                                .font(.subheadline.bold())
                                .foregroundStyle(progressionColor(progression))
                        }
                    }
                    progressionControls
                    Button { session.completeCurrent() } label: {
                        Label("Complete Set", systemImage: "checkmark.circle")
                            .font(.headline).frame(maxWidth: .infinity).padding(12)
                    }.buttonStyle(.borderedProminent).padding(.top, 8)
                }
                Text("UP NEXT").font(.caption.bold()).foregroundStyle(.secondary)
                if let next = session.nextExercise {
                    LiftCard {
                        HStack { Text(next.name).font(.title3.bold()); Spacer(); Text(next.prescription).foregroundStyle(.secondary) }
                    }
                }
                Text("THEN").font(.caption.bold()).foregroundStyle(.secondary)
                LiftCard { HStack { Text("Rest"); Spacer(); Text("\(Int(session.currentBlock?.restSeconds ?? 0) / 60):\(String(format: "%02d", Int(session.currentBlock?.restSeconds ?? 0) % 60))") } }
            }
        }
    }

    private var weightControls: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("TODAY'S WEIGHT")
                .font(.caption2.bold())
                .foregroundStyle(.secondary)
            HStack(spacing: 0) {
                Button { session.adjustCurrentWeight(by: -5) } label: {
                    Image(systemName: "minus")
                        .frame(width: 58, height: 48)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled((session.currentExercise?.targetWeight ?? 0) == 0)
                .accessibilityLabel("Decrease weight by 5 pounds")

                Divider().frame(height: 28)

                Button {
                    weightDraft = session.currentExercise?.targetWeight.formatted(.number.precision(.fractionLength(0...1))) ?? "0"
                    showingWeightEditor = true
                } label: {
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text(session.currentExercise?.targetWeight.formatted(.number.precision(.fractionLength(0...1))) ?? "0")
                            .font(.title2.bold().monospacedDigit())
                        Text("lb").font(.subheadline.bold()).foregroundStyle(.secondary)
                        Image(systemName: "pencil").font(.caption).foregroundStyle(LiftTheme.blue)
                    }
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Edit today's weight")

                Divider().frame(height: 28)

                Button { session.adjustCurrentWeight(by: 5) } label: {
                    Image(systemName: "plus")
                        .frame(width: 58, height: 48)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Increase weight by 5 pounds")
            }
            .foregroundStyle(LiftTheme.blue)
            .background(LiftTheme.raised, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
            Text("−5 / +5 for quick changes · tap the weight to type")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 4)
    }

    private var progressionControls: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("NEXT TIME")
                .font(.caption2.bold())
                .foregroundStyle(.secondary)
            HStack(spacing: 7) {
                ForEach(ProgressionIntent.allCases) { intent in
                    let selected = session.currentProgression == intent
                    Button { session.setCurrentProgression(selected ? nil : intent) } label: {
                        VStack(spacing: 4) {
                            Image(systemName: intent.systemImage).font(.subheadline.bold())
                            Text(intent.shortTitle).font(.caption2.bold())
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .foregroundStyle(selected ? .white : .secondary)
                        .background(selected ? progressionColor(intent) : LiftTheme.raised,
                                    in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(intent.title)
                }
            }
        }
        .padding(.top, 4)
    }

    private func progressionColor(_ intent: ProgressionIntent) -> Color {
        switch intent {
        case .decrease: LiftTheme.red
        case .maintain: LiftTheme.blue
        case .increase: LiftTheme.green
        }
    }

    private var restView: some View {
        VStack(spacing: 20) {
            Spacer()
            Text("REST").font(.title2.bold()).foregroundStyle(LiftTheme.green)
            Text(durationString(session.remainingTime))
                .font(.system(size: 78, weight: .bold, design: .rounded)).monospacedDigit().foregroundStyle(LiftTheme.green)
            if let next = session.nextExercise {
                Text("Up next").foregroundStyle(.secondary)
                LiftCard {
                    Text(next.name).font(.title2.bold())
                    Text("Set \(session.snapshot.currentRound) of \(session.currentBlock?.rounds ?? 0)").foregroundStyle(.secondary)
                    Text(next.prescription).font(.title3.bold()).padding(.top, 3)
                }
            }
            Spacer()
            HStack {
                Button("Skip", systemImage: "forward.fill") { session.skipTimer() }
                Spacer()
                Button("+\(addTimeSeconds) sec", systemImage: "plus") { session.addTime(Double(addTimeSeconds)) }
            }
            .buttonStyle(.borderedProminent).tint(LiftTheme.green)
        }
    }

    private var timedExerciseView: some View {
        VStack(spacing: 18) {
            Spacer()
            Text("TIMED STRETCH").font(.caption.bold()).foregroundStyle(LiftTheme.green)
            Text(session.currentExercise?.name ?? "Timed Exercise")
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)
            Text("Round \(session.snapshot.currentRound) of \(session.currentBlock?.rounds ?? 0)")
                .foregroundStyle(.secondary)
            Text(durationString(session.remainingTime))
                .font(.system(size: 78, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(LiftTheme.green)
            if let exercise = session.currentExercise, exercise.targetWeight > 0 {
                Text("\(exercise.targetWeight.formatted()) lb" + (exercise.isPerSide ? " · per side" : ""))
                    .font(.title3.bold())
            } else if session.currentExercise?.isPerSide == true {
                Text("Per side").font(.title3.bold())
            }
            if let next = session.nextExercise {
                Text("Up next").foregroundStyle(.secondary)
                LiftCard {
                    Text(next.name).font(.title2.bold())
                    Text(next.prescription).foregroundStyle(.secondary)
                }
            }
            Spacer()
            HStack {
                Button("Complete", systemImage: "checkmark") { session.completeCurrent() }
                Spacer()
                Button("+\(addTimeSeconds) sec", systemImage: "plus") { session.addTime(Double(addTimeSeconds)) }
            }
            .buttonStyle(.borderedProminent)
            .tint(LiftTheme.green)
        }
    }

    private var completionView: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "trophy.fill").font(.system(size: 72)).foregroundStyle(.yellow)
            Text("Workout Complete").font(.largeTitle.bold())
            Text("\(session.snapshot.completedSets.count) sets logged")
                .foregroundStyle(.secondary)
            Spacer()
            Button("Save Workout") { store.completeSession() }
                .buttonStyle(.borderedProminent).controlSize(.large)
            Button("Exit Without Saving", role: .destructive) { showingDiscard = true }
                .controlSize(.large)
        }
    }

    private var previousResult: CompletedSet? {
        guard let id = session.currentExercise?.id else { return nil }
        return store.history.lazy
            .flatMap(\.sets)
            .filter { $0.exerciseID == id }
            .max { $0.completedAt < $1.completedAt }
    }

    private var sessionHistoryView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text("THIS WORKOUT").font(.caption.bold()).foregroundStyle(.secondary)
                ForEach(session.snapshot.completedSets) { set in
                    LiftCard { HStack { Text(set.exerciseName).font(.headline); Spacer(); Text("\(set.weight.formatted()) × \(set.actualReps)").foregroundStyle(LiftTheme.blue) } }
                }
                if session.snapshot.completedSets.isEmpty { ContentUnavailableView("No Sets Yet", systemImage: "checkmark.circle") }
            }
        }
    }

    private func workoutTab(_ title: String, icon: String, page target: Int) -> some View {
        Button { page = target } label: {
            VStack(spacing: 3) { Image(systemName: icon); Text(title).font(.caption2) }
                .frame(maxWidth: .infinity).foregroundStyle(page == target ? LiftTheme.blue : .secondary)
        }
    }

    private var exerciseCode: String { session.currentBlock?.kind == .superset ? "A\(session.snapshot.currentExerciseIndex + 1)" : "A" }
    private var isTimedExercise: Bool {
        session.snapshot.phase != .resting && session.currentExercise?.duration != nil && session.snapshot.timerEndDate != nil
    }
    private var progressLabel: String {
        let kind = session.currentBlock?.kind == .superset ? "SUPERSET" : "WORK SET"
        return "\(kind) ROUND \(session.snapshot.currentRound) OF \(session.currentBlock?.rounds ?? 0)"
    }

    private func durationString(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded(.up)))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
