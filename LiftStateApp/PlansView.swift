import SwiftUI

struct PlansView: View {
    @Environment(AppStore.self) private var store
    @State private var selectedPlanID: UUID?
    @State private var showingRename = false
    @State private var planNameDraft = ""
    @State private var newDayRoute: PlanDayRoute?

    private var selectedPlan: WorkoutPlan? {
        store.plans.first { $0.id == selectedPlanID } ?? store.plans.first
    }

    var body: some View {
        ScrollView {
            if let plan = selectedPlan {
                LazyVStack(spacing: 12) {
                    ForEach(plan.days) { day in
                        SwipeLeftToDelete(label: day.name) {
                            withAnimation { store.deleteDay(day.id, from: plan.id) }
                        } content: {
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
                        }
                        .contextMenu {
                            Button {
                                store.start(plan: plan, day: day)
                            } label: {
                                Label("Start Workout", systemImage: "play.fill")
                            }
                            .disabled(day.blocks.flatMap(\.exercises).isEmpty)
                        } preview: {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(day.name).font(.title3.bold())
                                Text("\(day.blocks.flatMap(\.exercises).count) exercises")
                                    .foregroundStyle(.secondary)
                                Label("Ready to start", systemImage: "play.circle.fill")
                                    .foregroundStyle(LiftTheme.blue)
                            }
                            .padding()
                        }
                    }
                    Button { addDayAndEdit(in: plan.id) } label: {
                        Label("Add Day", systemImage: "plus")
                            .frame(maxWidth: .infinity).padding(12)
                            .background(RoundedRectangle(cornerRadius: 12).stroke(LiftTheme.blue))
                    }
                }
                .padding(.horizontal, 16)
            }
        }
        .background(LiftTheme.background)
        .navigationTitle(selectedPlan?.name ?? "Workout Plans")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Menu {
                    Section("Workout Plans") {
                        ForEach(store.plans) { plan in
                            Button {
                                selectedPlanID = plan.id
                            } label: {
                                Label(plan.name, systemImage: plan.id == selectedPlan?.id ? "checkmark" : "calendar")
                            }
                        }
                    }
                    Section {
                        Button("New Plan", systemImage: "plus") {
                            selectedPlanID = store.createPlan()
                        }
                        Button("Rename Plan", systemImage: "pencil") {
                            guard let plan = selectedPlan else { return }
                            planNameDraft = plan.name
                            showingRename = true
                        }
                        Button("Duplicate Plan", systemImage: "doc.on.doc") {
                            guard let id = selectedPlan?.id else { return }
                            selectedPlanID = store.duplicatePlan(id)
                        }
                    }
                } label: {
                    Image(systemName: "line.3.horizontal")
                }
                .accessibilityLabel("Workout plan menu")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Add", systemImage: "plus") {
                    if let id = selectedPlan?.id { addDayAndEdit(in: id) }
                }
                .labelStyle(.iconOnly)
            }
        }
        .navigationDestination(for: PlanDayRoute.self) { route in DayEditorView(route: route) }
        .navigationDestination(isPresented: Binding(
            get: { newDayRoute != nil },
            set: { if !$0 { newDayRoute = nil } }
        )) {
            if let newDayRoute {
                DayEditorView(route: newDayRoute)
            }
        }
        .alert("Rename Workout Plan", isPresented: $showingRename) {
            TextField("Plan name", text: $planNameDraft)
            Button("Cancel", role: .cancel) {}
            Button("Save") {
                if let id = selectedPlan?.id { store.renamePlan(id, to: planNameDraft) }
            }
        }
    }

    private func addDayAndEdit(in planID: UUID) {
        guard let dayID = store.addDay(to: planID) else { return }
        newDayRoute = PlanDayRoute(planID: planID, dayID: dayID, startsInEditMode: true)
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

struct SwipeLeftToDelete<Content: View>: View {
    let label: String
    let action: () -> Void
    @ViewBuilder let content: Content
    @State private var offset: CGFloat = 0
    @State private var dragOrigin: CGFloat = 0
    @State private var isDragging = false
    @State private var showingDeleteConfirmation = false

    var body: some View {
        ZStack(alignment: .trailing) {
            Button(role: .destructive, action: requestDeletion) {
                Label("Delete \(label)", systemImage: "trash.fill")
                    .labelStyle(.iconOnly).font(.title2.bold()).foregroundStyle(.white)
                    .frame(width: 82).frame(maxHeight: .infinity)
            }
            .buttonStyle(.plain)
            .frame(maxHeight: .infinity)
            .background(LiftTheme.red, in: RoundedRectangle(cornerRadius: 14))

            content
                .offset(x: offset)
        }
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .highPriorityGesture(
            DragGesture(minimumDistance: 12)
                .onChanged { value in
                    guard abs(value.translation.width) > abs(value.translation.height) else { return }
                    if !isDragging {
                        isDragging = true
                        dragOrigin = offset
                    }
                    offset = min(0, max(-110, dragOrigin + value.translation.width))
                }
                .onEnded { value in
                    defer { isDragging = false }
                    let predictedOffset = dragOrigin + value.predictedEndTranslation.width
                    if predictedOffset < -150 {
                        requestDeletion()
                    } else {
                        withAnimation(.snappy) { offset = predictedOffset < -45 ? -82 : 0 }
                    }
                }
        )
        .confirmationDialog("Delete \(label)?", isPresented: $showingDeleteConfirmation, titleVisibility: .visible) {
            Button("Delete", role: .destructive, action: action)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This action cannot be undone.")
        }
    }

    private func requestDeletion() {
        withAnimation(.snappy) { offset = 0 }
        showingDeleteConfirmation = true
    }
}

struct PlanDayRoute: Hashable {
    let planID: UUID
    let dayID: UUID
    var startsInEditMode = false
}
