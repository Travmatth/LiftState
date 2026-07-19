import SwiftUI

struct HistoryView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        List(store.history) { workout in
            NavigationLink {
                List {
                    Section {
                        LabeledContent("Duration", value: Duration.seconds(workout.duration).formatted(.units()))
                        LabeledContent("Volume", value: "\(Int(workout.volume)) lb")
                    }
                    Section("Sets") {
                        ForEach(workout.sets) { set in
                            LabeledContent(set.exerciseName, value: "\(set.weight.formatted()) × \(set.actualReps)")
                        }
                    }
                }.navigationTitle(workout.dayName)
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(workout.dayName).font(.headline)
                    Text(workout.completedAt.formatted(date: .abbreviated, time: .shortened))
                    Text("\(workout.sets.count) sets · \(Int(workout.volume)) lb")
                }.font(.caption).foregroundStyle(.secondary)
            }
        }
        .overlay {
            if store.history.isEmpty {
                ContentUnavailableView("No Workouts Yet", systemImage: "figure.strengthtraining.traditional",
                                       description: Text("Completed workouts appear here automatically."))
            }
        }
        .navigationTitle("History")
    }
}
