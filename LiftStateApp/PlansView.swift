import SwiftUI

struct PlansView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        ScrollView {
            ForEach(store.plans) { plan in
                LazyVStack(spacing: 12) {
                    ForEach(plan.days) { day in
                        NavigationLink(value: PlanDayRoute(planID: plan.id, dayID: day.id)) {
                            HStack(spacing: 16) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 12).fill(color(for: day).opacity(0.16))
                                    Image(systemName: icon(for: day)).font(.system(size: 30, weight: .semibold))
                                        .foregroundStyle(color(for: day))
                                }.frame(width: 62, height: 62)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(dayNumber(day)).font(.headline)
                                    Text(dayFocus(day)).font(.subheadline).foregroundStyle(.secondary)
                                    Text("\(day.blocks.flatMap(\.exercises).count) Exercises")
                                        .font(.caption).foregroundStyle(.tertiary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(.tertiary)
                            }
                            .padding(12).background(LiftTheme.card, in: RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(.plain)
                        .swipeActions {
                            Button("Start", systemImage: "play.fill") { store.start(plan: plan, day: day) }
                                .tint(.green)
                        }
                    }
                    Button { store.addDay(to: plan.id) } label: {
                        Label("Add Day", systemImage: "plus")
                            .frame(maxWidth: .infinity).padding(12)
                            .background(RoundedRectangle(cornerRadius: 12).stroke(LiftTheme.blue))
                    }
                }
                .padding(.horizontal, 16)
            }
        }
        .background(LiftTheme.background)
        .navigationTitle(store.plans.first?.name ?? "Workout Plans")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) { Button("Menu", systemImage: "line.3.horizontal") {}.labelStyle(.iconOnly) }
            ToolbarItem(placement: .topBarTrailing) { Button("Add", systemImage: "plus") { if let id = store.plans.first?.id { store.addDay(to: id) } }.labelStyle(.iconOnly) }
        }
        .navigationDestination(for: PlanDayRoute.self) { route in DayEditorView(route: route) }
    }

    private func dayNumber(_ day: WorkoutDay) -> String { day.name.components(separatedBy: "—").first?.trimmingCharacters(in: .whitespaces) ?? day.name }
    private func dayFocus(_ day: WorkoutDay) -> String { day.name.components(separatedBy: "—").dropFirst().joined(separator: "—").trimmingCharacters(in: .whitespaces).isEmpty ? "Workout" : day.name.components(separatedBy: "—").dropFirst().joined(separator: "—").trimmingCharacters(in: .whitespaces) }
    private func color(for day: WorkoutDay) -> Color {
        let index = store.plans.flatMap(\.days).firstIndex(where: { $0.id == day.id }) ?? 0
        return [LiftTheme.red, LiftTheme.blue, LiftTheme.green][index % 3]
    }
    private func icon(for day: WorkoutDay) -> String {
        let focus = dayFocus(day).lowercased()
        if focus.contains("leg") { return "figure.strengthtraining.functional" }
        if focus.contains("pull") { return "figure.rower" }
        return "figure.strengthtraining.traditional"
    }
}

struct PlanDayRoute: Hashable {
    let planID: UUID
    let dayID: UUID
}
