import SwiftUI

struct HistoryView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(store.history) { workout in
                    NavigationLink {
                        WorkoutDetailView(workout: workout)
                    } label: {
                        LiftCard {
                            HStack {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(workout.dayName).font(.headline)
                                    Text(workout.completedAt.formatted(date: .abbreviated, time: .shortened))
                                        .font(.caption).foregroundStyle(.secondary)
                                    Text("\(workout.sets.count) sets · \(Int(workout.volume).formatted()) lb")
                                        .font(.subheadline).foregroundStyle(LiftTheme.blue)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                            }
                        }
                    }.buttonStyle(.plain)
                }
            }.padding(16)
        }
        .background(LiftTheme.background)
        .overlay {
            if store.history.isEmpty {
                ContentUnavailableView("No Workouts Yet", systemImage: "figure.strengthtraining.traditional",
                                       description: Text("Completed workouts appear here automatically."))
            }
        }
        .navigationTitle("Workout History")
    }
}

private struct WorkoutDetailView: View {
    let workout: WorkoutRecord
    var body: some View {
        List {
            Section {
                LabeledContent("Date", value: workout.completedAt.formatted(date: .long, time: .omitted))
                LabeledContent("Started", value: workout.startedAt.formatted(date: .omitted, time: .shortened))
                LabeledContent("Finished", value: workout.completedAt.formatted(date: .omitted, time: .shortened))
                LabeledContent("Duration", value: Duration.seconds(workout.duration).formatted(.units()))
                LabeledContent("Volume", value: "\(Int(workout.volume).formatted()) lb")
            }
            Section("Sets") {
                ForEach(workout.sets) { set in
                    VStack(alignment: .leading, spacing: 4) {
                        LabeledContent(set.exerciseName, value: "\(set.weight.formatted()) × \(set.actualReps)")
                        Text(set.completedAt.formatted(date: .omitted, time: .standard))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        if let progression = set.progression {
                            Label("Next time: \(progression.title)", systemImage: progression.systemImage)
                                .font(.caption.bold())
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }.scrollContentBackground(.hidden).background(LiftTheme.background).navigationTitle(workout.dayName)
    }
}

struct ExerciseHistoryView: View {
    @Environment(AppStore.self) private var store
    let exercise: Exercise

    private var sessions: [(date: Date, sets: [CompletedSet])] {
        store.history.compactMap { workout in
            let sets = workout.sets.filter { $0.exerciseID == exercise.id || $0.exerciseName == exercise.name }
            return sets.isEmpty ? nil : (workout.completedAt, sets)
        }
    }
    private var best: CompletedSet? { sessions.flatMap(\.sets).max { $0.weight < $1.weight } }
    private var latestProgression: ProgressionIntent? {
        sessions.lazy.compactMap { session in
            session.sets.reversed().first { $0.progression != nil }?.progression
        }.first
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Picker("View", selection: .constant(0)) {
                    Text("History").tag(0); Text("Stats").tag(1)
                }.pickerStyle(.segmented)
                if let latestProgression {
                    LiftCard {
                        HStack {
                            Label("Next workout", systemImage: latestProgression.systemImage)
                                .font(.subheadline.bold())
                            Spacer()
                            Text(latestProgression.title)
                                .font(.headline)
                                .foregroundStyle(LiftTheme.blue)
                        }
                    }
                }
                LiftCard {
                    ForEach(Array(sessions.enumerated()), id: \.offset) { index, session in
                        VStack(alignment: .leading, spacing: 5) {
                            let isToday = Calendar.current.isDateInToday(session.date)
                            Text(isToday ? "Today" : session.date.formatted(date: .abbreviated, time: .omitted))
                                .font(.subheadline.bold()).foregroundStyle(isToday ? LiftTheme.blue : .secondary)
                            HStack {
                                Text(setsSummary(session.sets)).font(.headline)
                                Spacer()
                                Text("Vol. \(Int(session.sets.reduce(0) { $0 + $1.weight * Double($1.actualReps) }).formatted()) lb")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }.padding(.vertical, 8)
                        if index < sessions.count - 1 { Divider() }
                    }
                    if sessions.isEmpty { Text("Complete this exercise to begin its history.").foregroundStyle(.secondary) }
                }
                if let best {
                    LiftCard {
                        Label("Personal Best", systemImage: "trophy.fill").foregroundStyle(.yellow)
                        Text("\(best.weight.formatted()) × \(best.actualReps)").font(.title2.bold()).padding(.top, 4)
                        Text(best.completedAt.formatted(date: .abbreviated, time: .omitted)).font(.caption).foregroundStyle(.secondary)
                    }
                }
            }.padding(16)
        }.background(LiftTheme.background).navigationTitle(exercise.name)
    }
    private func setsSummary(_ sets: [CompletedSet]) -> String {
        guard let first = sets.first else { return "" }
        return "\(first.weight.formatted()) × " + sets.map { String($0.actualReps) }.joined(separator: ", ")
    }
}
