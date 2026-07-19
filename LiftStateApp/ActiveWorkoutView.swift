import SwiftUI

struct ActiveWorkoutView: View {
    @Environment(AppStore.self) private var store
    @Bindable var session: WorkoutSession
    @State private var showingFinish = false

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 1)) { _ in
                Group {
                    if session.snapshot.phase == .completed { completionView }
                    else if session.snapshot.phase == .resting { restView }
                    else { exerciseView }
                }
                .padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(.systemGroupedBackground))
                .onChange(of: Int(session.remainingTime)) { _, remaining in
                    if remaining == 0, session.snapshot.timerEndDate != nil { session.timerDidExpire() }
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("End", role: .destructive) { showingFinish = true }
                }
                ToolbarItem(placement: .principal) { Text(session.snapshot.day.name).font(.headline) }
            }
            .confirmationDialog("End this workout?", isPresented: $showingFinish) {
                Button("Finish and Save") { session.finishEarly(); store.completeSession() }
                Button("Keep Working", role: .cancel) {}
            }
        }
    }

    private var exerciseView: some View {
        VStack(spacing: 18) {
            Spacer()
            Text(session.currentExercise?.name.uppercased() ?? "EXERCISE")
                .font(.largeTitle.bold()).multilineTextAlignment(.center)
            Text("Set \(session.snapshot.currentRound) of \(session.currentBlock?.rounds ?? 0)")
                .font(.title2).foregroundStyle(.secondary)
            Text(session.currentExercise?.prescription ?? "")
                .font(.system(size: 42, weight: .black, design: .rounded))
            if let previous = previousResult {
                Text("Last time: \(previous.weight.formatted()) × \(previous.actualReps)")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
            if let next = session.nextExercise {
                VStack(spacing: 5) {
                    Text("NEXT").font(.caption.bold()).foregroundStyle(.secondary)
                    Text(next.name).font(.headline)
                    Text(next.prescription).foregroundStyle(.secondary)
                }
            }
            Button {
                session.completeCurrent()
            } label: {
                Label("Complete Set", systemImage: "checkmark.circle.fill")
                    .font(.title2.bold()).frame(maxWidth: .infinity).padding()
            }
            .buttonStyle(.borderedProminent).tint(.green)
        }
    }

    private var restView: some View {
        VStack(spacing: 24) {
            Spacer()
            Text("REST").font(.largeTitle.bold()).foregroundStyle(.orange)
            Text(durationString(session.remainingTime))
                .font(.system(size: 76, weight: .black, design: .rounded)).monospacedDigit()
            if let next = session.nextExercise {
                Text("Up next").foregroundStyle(.secondary)
                Text(next.name).font(.title2.bold())
                Text("Set \(session.snapshot.currentRound) of \(session.currentBlock?.rounds ?? 0) · \(next.prescription)")
                    .multilineTextAlignment(.center)
            }
            Spacer()
            HStack {
                Button("Skip", systemImage: "forward.fill") { session.skipTimer() }
                Spacer()
                Button("+30 sec", systemImage: "plus") { session.addTime(30) }
            }
            .buttonStyle(.borderedProminent)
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
        }
    }

    private var previousResult: CompletedSet? {
        guard let id = session.currentExercise?.id else { return nil }
        return store.history.lazy.flatMap(\.sets).first { $0.exerciseID == id }
    }

    private func durationString(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded(.up)))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

