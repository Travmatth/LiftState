import SwiftUI

struct PlansView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        List {
            ForEach(store.plans) { plan in
                Section(plan.name) {
                    ForEach(plan.days) { day in
                        NavigationLink(value: PlanDayRoute(planID: plan.id, dayID: day.id)) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(day.name).font(.headline)
                                Text("\(day.blocks.count) blocks · \(day.blocks.flatMap(\.exercises).count) exercises")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        .swipeActions {
                            Button("Start", systemImage: "play.fill") { store.start(plan: plan, day: day) }
                                .tint(.green)
                        }
                    }
                    Button("Add Day", systemImage: "plus") { store.addDay(to: plan.id) }
                }
            }
        }
        .navigationTitle("Workout Plans")
        .navigationDestination(for: PlanDayRoute.self) { route in DayEditorView(route: route) }
    }
}

struct PlanDayRoute: Hashable {
    let planID: UUID
    let dayID: UUID
}

