import SwiftUI
import UIKit

struct DayEditorView: View {
    @Environment(AppStore.self) private var store
    let route: PlanDayRoute
    @State private var showingBlockTypes = false
    @State private var showingExerciseEditor = false
    @State private var targetBlockID: UUID?
    @State private var editingExerciseID: UUID?
    @State private var exerciseDraft = Exercise(name: "", targetReps: 8, targetWeight: 0)
    @State private var isEditingDay: Bool

    init(route: PlanDayRoute) {
        self.route = route
        _isEditingDay = State(initialValue: route.startsInEditMode)
    }

    private var planIndex: Int? { store.plans.firstIndex { $0.id == route.planID } }
    private var dayIndex: Int? {
        guard let planIndex else { return nil }
        return store.plans[planIndex].days.firstIndex { $0.id == route.dayID }
    }

    var body: some View {
        if let planIndex, let dayIndex {
            @Bindable var store = store
            let plan = store.plans[planIndex]
            ScrollView {
                VStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 7) {
                        Text("DAY NAME").font(.caption.bold()).foregroundStyle(.secondary)
                        if isEditingDay {
                            TextField("e.g. Day 4 — Upper Body", text: $store.plans[planIndex].days[dayIndex].name)
                                .font(.title3.bold())
                                .textInputAutocapitalization(.words)
                                .submitLabel(.done)
                        } else {
                            Text(store.plans[planIndex].days[dayIndex].name)
                                .font(.title3.bold())
                        }
                    }
                    .padding(16)
                    .background(LiftTheme.card, in: RoundedRectangle(cornerRadius: 14))

                    ForEach(Array($store.plans[planIndex].days[dayIndex].blocks.enumerated()), id: \.element.id) { blockIndex, $block in
                        VStack(spacing: 0) {
                            HStack {
                                Text(String(UnicodeScalar(65 + blockIndex)!))
                                    .font(.caption.bold()).foregroundStyle(LiftTheme.red)
                                Text(block.displayName).font(.caption.bold()).foregroundStyle(.secondary)
                                Text("· \(block.rounds) Rounds").font(.caption).foregroundStyle(.secondary)
                                if block.kind != .timed { Text("· Rest \(Int(block.restSeconds))s").font(.caption).foregroundStyle(.secondary) }
                                Spacer()
                            }.padding(12)
                            Divider().overlay(.white.opacity(0.08))
                            ForEach(Array($block.exercises.enumerated()), id: \.element.id) { exerciseIndex, $exercise in
                                if isEditingDay {
                                    SwipeLeftToDelete(label: exercise.name) {
                                        withAnimation {
                                            store.deleteExercise(
                                                exercise.id,
                                                from: block.id,
                                                in: route.dayID,
                                                planID: route.planID
                                            )
                                        }
                                    } content: {
                                        exerciseRow(exercise, index: exerciseIndex, block: block, isEditable: true)
                                    }
                                } else {
                                    exerciseRow(exercise, index: exerciseIndex, block: block, isEditable: false)
                                }
                                if exerciseIndex < block.exercises.count - 1 { Divider().padding(.leading, 50) }
                            }
                            if isEditingDay {
                                Button {
                                    targetBlockID = block.id
                                    editingExerciseID = nil
                                    exerciseDraft = Exercise(
                                        name: "",
                                        targetReps: block.kind == .timed ? 0 : 8,
                                        targetWeight: 0,
                                        duration: block.kind == .timed ? 45 : nil
                                    )
                                    showingExerciseEditor = true
                                } label: {
                                    Label("Add Exercise", systemImage: "plus").font(.caption.bold())
                                        .frame(maxWidth: .infinity).padding(.vertical, 9)
                                }
                                Divider().overlay(.white.opacity(0.08))
                                HStack(spacing: 12) {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text("ROUNDS")
                                            .font(.caption2.bold())
                                            .foregroundStyle(.secondary)
                                        HStack(spacing: 0) {
                                            Button {
                                                block.rounds = max(1, block.rounds - 1)
                                            } label: {
                                                Image(systemName: "minus")
                                                    .frame(width: 44, height: 40, alignment: .center)
                                                    .contentShape(Rectangle())
                                            }
                                            .buttonStyle(.plain)
                                            .disabled(block.rounds == 1)

                                            Text("\(block.rounds)")
                                                .font(.subheadline.bold().monospacedDigit())
                                                .frame(minWidth: 38, minHeight: 40, alignment: .center)

                                            Button {
                                                block.rounds = min(20, block.rounds + 1)
                                            } label: {
                                                Image(systemName: "plus")
                                                    .frame(width: 44, height: 40, alignment: .center)
                                                    .contentShape(Rectangle())
                                            }
                                            .buttonStyle(.plain)
                                            .disabled(block.rounds == 20)
                                        }
                                        .frame(height: 40, alignment: .center)
                                        .background(LiftTheme.raised, in: RoundedRectangle(cornerRadius: 10))
                                    }

                                    Spacer(minLength: 8)
                                    if block.kind != .timed {
                                        VStack(alignment: .trailing, spacing: 6) {
                                            Text("REST")
                                                .font(.caption2.bold())
                                                .foregroundStyle(.secondary)
                                            Menu {
                                                ForEach([0, 30, 45, 60, 90, 120, 180], id: \.self) { value in
                                                    Button(value == 0 ? "No rest" : "\(value) sec") {
                                                        block.restSeconds = Double(value)
                                                    }
                                                }
                                            } label: {
                                                HStack(spacing: 6) {
                                                    Text(block.restSeconds == 0 ? "None" : "\(Int(block.restSeconds)) sec")
                                                    Image(systemName: "chevron.up.chevron.down")
                                                        .font(.caption2)
                                                }
                                                .font(.subheadline.bold())
                                                .frame(height: 34)
                                                .padding(.horizontal, 12)
                                                .background(LiftTheme.raised, in: RoundedRectangle(cornerRadius: 10))
                                            }
                                        }
                                    }
                                }
                                .padding(12)
                            }
                        }
                        .background(LiftTheme.card, in: RoundedRectangle(cornerRadius: 14))
                    }
                    if isEditingDay {
                        Button { showingBlockTypes = true } label: {
                            Label("Add Block", systemImage: "plus")
                                .frame(maxWidth: .infinity).padding(12).background(LiftTheme.raised, in: RoundedRectangle(cornerRadius: 12))
                        }
                    } else {
                        Button {
                            store.start(plan: plan, day: store.plans[planIndex].days[dayIndex])
                        } label: {
                            Label("Start Workout", systemImage: "play.fill").font(.headline)
                                .frame(maxWidth: .infinity).padding(14)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
                .padding(16)
            }.background(LiftTheme.background)
            .navigationTitle(store.plans[planIndex].days[dayIndex].name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(isEditingDay ? "Save" : "Edit") {
                        withAnimation(.snappy) { isEditingDay.toggle() }
                    }
                    .fontWeight(isEditingDay ? .semibold : .regular)
                }
            }
            .confirmationDialog("Block Type", isPresented: $showingBlockTypes) {
                ForEach(BlockKind.allCases) { kind in
                    Button(kind.title) { store.addBlock(kind, to: route.dayID, in: route.planID) }
                }
            }
            .sheet(isPresented: $showingExerciseEditor) {
                NavigationStack {
                    ExerciseEditorView(exercise: $exerciseDraft)
                        .navigationTitle(editingExerciseID == nil ? "Add Exercise" : "Edit Exercise")
                        .safeAreaInset(edge: .bottom) {
                            VStack(spacing: 10) {
                                Button {
                                    guard let targetBlockID else { return }
                                    if let editingExerciseID {
                                        store.updateExercise(
                                            editingExerciseID,
                                            with: exerciseDraft,
                                            in: targetBlockID,
                                            dayID: route.dayID,
                                            planID: route.planID
                                        )
                                    } else {
                                        store.addExercise(
                                            exerciseDraft,
                                            to: targetBlockID,
                                            in: route.dayID,
                                            planID: route.planID
                                        )
                                    }
                                    showingExerciseEditor = false
                                } label: {
                                    Label(editingExerciseID == nil ? "Save Exercise" : "Save Changes", systemImage: "checkmark")
                                        .font(.headline)
                                        .frame(maxWidth: .infinity)
                                        .padding(12)
                                }
                                .buttonStyle(.borderedProminent)
                                .disabled(exerciseDraft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                                Button("Quit Without Saving", role: .destructive) {
                                    showingExerciseEditor = false
                                }
                            }
                            .padding(16)
                            .background(.ultraThinMaterial)
                        }
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button("Cancel") { showingExerciseEditor = false }
                            }
                        }
                }
                .interactiveDismissDisabled()
            }
        } else {
            ContentUnavailableView("Day Not Found", systemImage: "exclamationmark.triangle")
        }
    }

    @ViewBuilder
    private func exerciseRow(_ exercise: Exercise, index: Int, block: ExerciseBlock, isEditable: Bool) -> some View {
        let row = HStack(spacing: 10) {
            Text(block.kind == .superset ? "A\(index + 1)" : "\(index + 1)")
                .font(.subheadline.bold()).foregroundStyle(block.kind == .superset ? LiftTheme.red : .secondary)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 3) {
                Text(exercise.name).font(.headline)
                Text("\(block.rounds) × \(exercise.prescription)").font(.caption).foregroundStyle(.secondary)
                if !exercise.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text(exercise.notes)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer()
            if isEditable {
                Image(systemName: "line.3.horizontal").foregroundStyle(.tertiary)
            }
        }
        .padding(12)
        .background(LiftTheme.card)

        if isEditable {
            Button {
                targetBlockID = block.id
                editingExerciseID = exercise.id
                exerciseDraft = exercise
                showingExerciseEditor = true
            } label: {
                row
            }
            .buttonStyle(.plain)
        } else {
            row
        }
    }
}

struct ExerciseEditorView: View {
    @Binding var exercise: Exercise

    var body: some View {
        Form {
            TextField("Exercise name", text: $exercise.name)
            Picker("Format", selection: Binding(
                get: { exercise.duration != nil },
                set: { isTimed in
                    if isTimed {
                        exercise.duration = 45
                        exercise.targetReps = 0
                    } else {
                        exercise.duration = nil
                        exercise.targetReps = exercise.targetReps > 0 ? exercise.targetReps : 8
                    }
                }
            )) {
                Text("Weight & Reps").tag(false)
                Text("Timed Stretch").tag(true)
            }
            .pickerStyle(.segmented)

            if exercise.duration != nil {
                Stepper("Hold duration: \(Int(exercise.duration ?? 0)) sec", value: Binding(
                    get: { exercise.duration ?? 45 }, set: { exercise.duration = $0 }
                ), in: 5...600, step: 5)
                LabeledContent("Optional weight") {
                    EndAlignedWeightField(value: $exercise.targetWeight, placeholder: "0 lb")
                        .frame(width: 110, height: 30)
                }
                Toggle("Per side", isOn: $exercise.isPerSide)
            } else {
                Stepper("Target reps: \(exercise.targetReps)", value: $exercise.targetReps, in: 1...100)
                LabeledContent("Weight") {
                    EndAlignedWeightField(value: $exercise.targetWeight, placeholder: "lb")
                        .frame(width: 110, height: 30)
                }
                Toggle("Per side", isOn: $exercise.isPerSide)
            }
            TextField("Notes", text: $exercise.notes, axis: .vertical)
        }
        .scrollContentBackground(.hidden).background(LiftTheme.background)
        .navigationTitle(exercise.name.isEmpty ? "New Exercise" : exercise.name)
    }
}

private struct EndAlignedWeightField: UIViewRepresentable {
    @Binding var value: Double
    let placeholder: String
    private static let formatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 2
        return formatter
    }()

    func makeCoordinator() -> Coordinator { Coordinator(value: $value) }

    func makeUIView(context: Context) -> EndCursorTextField {
        let field = EndCursorTextField()
        field.delegate = context.coordinator
        field.keyboardType = .decimalPad
        field.textAlignment = .right
        field.textColor = .label
        field.font = .preferredFont(forTextStyle: .body)
        field.placeholder = placeholder
        field.adjustsFontForContentSizeCategory = true
        field.addTarget(context.coordinator, action: #selector(Coordinator.changed(_:)), for: .editingChanged)
        return field
    }

    func updateUIView(_ field: EndCursorTextField, context: Context) {
        context.coordinator.value = $value
        guard !field.isFirstResponder else { return }
        field.text = Self.formatter.string(from: NSNumber(value: value))
    }

    final class Coordinator: NSObject, UITextFieldDelegate {
        var value: Binding<Double>

        init(value: Binding<Double>) { self.value = value }

        @objc func changed(_ field: UITextField) {
            let text = field.text?.replacingOccurrences(of: Locale.current.decimalSeparator ?? ".", with: ".") ?? ""
            if let number = Double(text) { value.wrappedValue = max(0, number) }
        }

        func textFieldDidBeginEditing(_ textField: UITextField) {
            textField.selectedTextRange = textField.textRange(from: textField.endOfDocument, to: textField.endOfDocument)
        }

        func textFieldDidEndEditing(_ textField: UITextField) {
            if textField.text?.isEmpty == true {
                value.wrappedValue = 0
                textField.text = "0"
            }
        }
    }
}

private final class EndCursorTextField: UITextField {
    override func closestPosition(to point: CGPoint) -> UITextPosition? { endOfDocument }
}
