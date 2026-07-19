import SwiftUI

struct DayEditorView: View {
    @Environment(AppStore.self) private var store
    let route: PlanDayRoute
    @State private var showingBlockTypes = false

    private var planIndex: Int? { store.plans.firstIndex { $0.id == route.planID } }
    private var dayIndex: Int? {
        guard let planIndex else { return nil }
        return store.plans[planIndex].days.firstIndex { $0.id == route.dayID }
    }

    var body: some View {
        if let planIndex, let dayIndex {
            @Bindable var store = store
            let plan = store.plans[planIndex]
            List {
                Section {
                    TextField("Day name", text: $store.plans[planIndex].days[dayIndex].name)
                        .font(.title3.bold())
                }
                ForEach($store.plans[planIndex].days[dayIndex].blocks) { $block in
                    Section {
                        ForEach($block.exercises) { $exercise in
                            NavigationLink {
                                ExerciseEditorView(exercise: $exercise)
                            } label: {
                                VStack(alignment: .leading) {
                                    Text(exercise.name).font(.headline)
                                    Text(exercise.prescription).foregroundStyle(.secondary)
                                }
                            }
                        }
                        .onDelete { block.exercises.remove(atOffsets: $0) }
                        .onMove { block.exercises.move(fromOffsets: $0, toOffset: $1) }

                        Stepper("\(block.rounds) rounds", value: $block.rounds, in: 1...20)
                        if block.kind != .timed {
                            Stepper("Rest: \(Int(block.restSeconds)) sec", value: $block.restSeconds, in: 0...600, step: 15)
                        }
                    } header: {
                        Label(block.displayName, systemImage: block.kind == .superset ? "arrow.triangle.2.circlepath" : "figure.strengthtraining.traditional")
                    }
                }
                .onMove { store.plans[planIndex].days[dayIndex].blocks.move(fromOffsets: $0, toOffset: $1) }
                .onDelete { store.plans[planIndex].days[dayIndex].blocks.remove(atOffsets: $0) }

                Button("Add Block", systemImage: "plus.rectangle.on.rectangle") { showingBlockTypes = true }
                Button("Start Workout", systemImage: "play.fill") {
                    store.start(plan: plan, day: store.plans[planIndex].days[dayIndex])
                }
                .buttonStyle(.borderedProminent)
            }
            .navigationTitle(store.plans[planIndex].days[dayIndex].name)
            .toolbar { EditButton() }
            .confirmationDialog("Block Type", isPresented: $showingBlockTypes) {
                ForEach(BlockKind.allCases) { kind in
                    Button(kind.title) { store.addBlock(kind, to: route.dayID, in: route.planID) }
                }
            }
        } else {
            ContentUnavailableView("Day Not Found", systemImage: "exclamationmark.triangle")
        }
    }
}

struct ExerciseEditorView: View {
    @Binding var exercise: Exercise

    var body: some View {
        Form {
            TextField("Exercise name", text: $exercise.name)
            if exercise.duration != nil {
                Stepper("Duration: \(Int(exercise.duration ?? 0)) sec", value: Binding(
                    get: { exercise.duration ?? 45 }, set: { exercise.duration = $0 }
                ), in: 5...600, step: 5)
                Toggle("Per side", isOn: $exercise.isPerSide)
            } else {
                Stepper("Target reps: \(exercise.targetReps)", value: $exercise.targetReps, in: 1...100)
                LabeledContent("Weight") {
                    TextField("lb", value: $exercise.targetWeight, format: .number)
                        .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                }
            }
            TextField("Notes", text: $exercise.notes, axis: .vertical)
        }
        .navigationTitle(exercise.name)
    }
}

