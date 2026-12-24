import SwiftData
import SwiftUI

struct WorkoutLoggerView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(LiveActivityManager.self) private var timerManager

    @Query(filter: #Predicate<WorkoutSession> { $0.isCompleted }, sort: \WorkoutSession.completedAt, order: .reverse)
    private var completedSessions: [WorkoutSession]

    @AppStorage("defaultRestSeconds") private var defaultRestSeconds: Int = 90
    @AppStorage("weightStepIncrement") private var weightStepIncrement: Double = 5.0

    @Bindable var session: WorkoutSession

    @State private var showAddExercise = false
    @State private var newExerciseName = ""
    @State private var plateCalcContext: PlateCalcContext?
    @State private var showFinishSheet = false
    @State private var showDiscardAlert = false

    private struct PlateCalcContext: Identifiable {
        let id = UUID()
        let exerciseName: String
        let initialWeight: Double
    }

    private let restPresets = [60, 90, 120, 150, 180]

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                sessionSummaryHeader

                ForEach(Array(session.sortedExercises.enumerated()), id: \.element.id) { index, exercise in
                    exerciseCard(
                        exercise: exercise,
                        previousExercise: index > 0 ? session.sortedExercises[index - 1] : nil
                    )
                }

                Button {
                    showAddExercise = true
                } label: {
                    Label("Add Exercise", systemImage: "plus.circle.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .tint(.orange)
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)
            .padding(.bottom, 130)
        }
        .navigationTitle(session.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Close") { dismiss() }
            }
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 12) {
                    Menu {
                        Picker("Weight Step", selection: $weightStepIncrement) {
                            Text("±2.5 lb").tag(2.5)
                            Text("±5 lb").tag(5.0)
                            Text("±10 lb").tag(10.0)
                        }
                        Picker("Default Rest", selection: $defaultRestSeconds) {
                            ForEach(restPresets, id: \.self) { secs in
                                Text("\(secs)s").tag(secs)
                            }
                        }
                        Divider()
                        Button("Discard Workout", role: .destructive) {
                            showDiscardAlert = true
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }

                    Button("Finish") {
                        showFinishSheet = true
                    }
                    .fontWeight(.bold)
                    .tint(.green)
                }
            }
        }
        .sheet(isPresented: $showAddExercise) {
            addExerciseSheet
        }
        .sheet(item: $plateCalcContext) { ctx in
            PlateCalculatorSheet(exerciseName: ctx.exerciseName, initialWeight: ctx.initialWeight)
        }
        .sheet(isPresented: $showFinishSheet) {
            finishWorkoutSheet
        }
        .alert("Discard Workout?", isPresented: $showDiscardAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Discard", role: .destructive) {
                timerManager.skipTimer()
                modelContext.delete(session)
                try? modelContext.save()
                dismiss()
            }
        } message: {
            Text("All sets logged in this session will be deleted.")
        }
    }

    private var sessionSummaryHeader: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let elapsed = max(0, Int(context.date.timeIntervalSince(session.startedAt)))
            let minutes = elapsed / 60
            let seconds = elapsed % 60

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(format: "%d:%02d", minutes, seconds))
                        .font(.title3.weight(.bold).monospacedDigit())
                    Text("Elapsed")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                VStack(alignment: .center, spacing: 2) {
                    Text("\(Int(session.totalWorkingVolume)) lb")
                        .font(.title3.weight(.bold).monospacedDigit())
                        .foregroundStyle(.orange)
                    Text("Working Vol.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(session.completedWorkingSetsCount)")
                        .font(.title3.weight(.bold).monospacedDigit())
                    Text("Sets Done")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    private func exerciseCard(exercise: ExerciseLog, previousExercise: ExerciseLog?) -> some View {
        let isSuperset = exercise.supersetGroupId != nil
        let sortedSets = exercise.sortedSets
        let sampleWeight = sortedSets.map(\.weight).max() ?? 135

        return HStack(spacing: 0) {
            if isSuperset {
                RoundedRectangle(cornerRadius: 3)
                    .fill(Color.indigo)
                    .frame(width: 5)
                    .padding(.vertical, 8)
                    .padding(.trailing, 8)
            }

            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(exercise.name)
                                .font(.headline)
                            if isSuperset {
                                Text("SUPERSET")
                                    .font(.caption2.weight(.heavy))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.indigo.opacity(0.18), in: Capsule())
                                    .foregroundStyle(.indigo)
                            }
                        }
                        Text("Rest \(exercise.restSeconds)s · Vol \(Int(exercise.workingVolume)) lb")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Button {
                        plateCalcContext = PlateCalcContext(
                            exerciseName: exercise.name,
                            initialWeight: sampleWeight > 0 ? sampleWeight : 135
                        )
                    } label: {
                        Image(systemName: "scalemass.fill")
                            .font(.subheadline)
                            .padding(8)
                            .background(Color.orange.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .foregroundStyle(.orange)
                    }
                    .accessibilityLabel("Plate Calculator")

                    Menu {
                        Menu("Rest Duration") {
                            ForEach(restPresets, id: \.self) { secs in
                                Button("\(secs)s") {
                                    exercise.restSeconds = secs
                                    try? modelContext.save()
                                }
                            }
                        }

                        if let prev = previousExercise {
                            if exercise.supersetGroupId == nil || exercise.supersetGroupId != prev.supersetGroupId {
                                Button {
                                    let groupId = prev.supersetGroupId ?? UUID()
                                    prev.supersetGroupId = groupId
                                    exercise.supersetGroupId = groupId
                                    try? modelContext.save()
                                } label: {
                                    Label("Link Superset with Previous", systemImage: "link")
                                }
                            }
                        }

                        if exercise.supersetGroupId != nil {
                            Button {
                                exercise.supersetGroupId = nil
                                try? modelContext.save()
                            } label: {
                                Label("Unlink Superset", systemImage: "link.badge.plus")
                            }
                        }

                        Divider()

                        Button(role: .destructive) {
                            modelContext.delete(exercise)
                            try? modelContext.save()
                        } label: {
                            Label("Remove Exercise", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.subheadline)
                            .padding(8)
                            .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .foregroundStyle(.primary)
                    }
                }

                ForEach(Array(sortedSets.enumerated()), id: \.element.id) { setIndex, set in
                    SetLoggerRow(
                        setNumber: setIndex + 1,
                        set: set,
                        weightStep: weightStepIncrement,
                        onCompleteToggle: { wasCompleted in
                            if wasCompleted && set.tag.countsTowardVolume {
                                timerManager.startRestTimer(
                                    exerciseName: exercise.name,
                                    nextSetNumber: min(sortedSets.count, setIndex + 2),
                                    durationSeconds: exercise.restSeconds
                                )
                            }
                            try? modelContext.save()
                        },
                        onDelete: {
                            modelContext.delete(set)
                            try? modelContext.save()
                        }
                    )
                }

                Button {
                    let last = sortedSets.last
                    let nextSet = SetLog(
                        orderIndex: (last?.orderIndex ?? -1) + 1,
                        weight: last?.weight ?? 0,
                        reps: last?.reps ?? 10,
                        isCompleted: false,
                        tag: .working,
                        exercise: exercise
                    )
                    exercise.sets.append(nextSet)
                    try? modelContext.save()
                } label: {
                    Label("Add Set", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }

    private var addExerciseSheet: some View {
        NavigationStack {
            Form {
                Section("Exercise") {
                    TextField("e.g., Barbell Bench Press", text: $newExerciseName)
                }
                Section {
                    Text("Weights and reps auto-fill from your most recent completed session if you have logged this exercise before.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Add Exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showAddExercise = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        addExercise(named: newExerciseName)
                        newExerciseName = ""
                        showAddExercise = false
                    }
                    .disabled(newExerciseName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private var finishWorkoutSheet: some View {
        NavigationStack {
            Form {
                Section("Session Summary") {
                    LabeledContent("Workout", value: session.name)
                    LabeledContent("Working Sets", value: "\(session.completedWorkingSetsCount)")
                    LabeledContent("Working Volume", value: "\(Int(session.totalWorkingVolume)) lb")
                }
                Section("Post-Workout Notes") {
                    TextEditor(text: $session.notes)
                        .frame(minHeight: 110)
                }
            }
            .navigationTitle("Finish Workout")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Keep Training") { showFinishSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save & Finish") {
                        session.isCompleted = true
                        session.completedAt = .now
                        try? modelContext.save()
                        timerManager.skipTimer()
                        showFinishSheet = false
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
        }
    }

    private func addExercise(named rawName: String) {
        let trimmed = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let nextOrder = (session.exercises.map(\.orderIndex).max() ?? -1) + 1
        let log = ExerciseLog(
            name: trimmed,
            orderIndex: nextOrder,
            restSeconds: defaultRestSeconds,
            session: session
        )

        let prev = latestExerciseLog(named: trimmed)
        let prevSets = prev?.sortedSets ?? []
        let targetCount = max(3, prevSets.count)

        log.sets = (0..<targetCount).map { idx in
            let match = idx < prevSets.count ? prevSets[idx] : prevSets.last
            return SetLog(
                orderIndex: idx,
                weight: match?.weight ?? 0,
                reps: match?.reps ?? 10,
                isCompleted: false,
                tag: .working,
                exercise: log
            )
        }

        session.exercises.append(log)
        try? modelContext.save()
    }

    private func latestExerciseLog(named name: String) -> ExerciseLog? {
        let target = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        for pastSession in completedSessions {
            if let match = pastSession.sortedExercises.first(where: {
                $0.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == target
            }) {
                return match
            }
        }
        return nil
    }
}

private struct SetLoggerRow: View {
    let setNumber: Int
    @Bindable var set: SetLog
    let weightStep: Double
    let onCompleteToggle: (Bool) -> Void
    let onDelete: () -> Void

    private var tagColor: Color {
        switch set.tag {
        case .working: return .orange
        case .warmup: return .gray
        case .drop: return .purple
        case .failure: return .red
        }
    }

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Menu {
                    ForEach(SetTag.allCases) { tag in
                        Button(tag.displayName) {
                            set.tag = tag
                        }
                    }
                    Divider()
                    Button("Delete Set", role: .destructive, action: onDelete)
                } label: {
                    VStack(spacing: 1) {
                        Text("\(setNumber)")
                            .font(.caption.weight(.bold).monospacedDigit())
                        Text(set.tag.shortLabel)
                            .font(.caption2.weight(.heavy))
                    }
                    .frame(width: 34, height: 44)
                    .background(tagColor.opacity(0.18), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .foregroundStyle(tagColor)
                }

                // Weight stepper
                HStack(spacing: 4) {
                    Button {
                        set.weight = max(0, set.weight - weightStep)
                    } label: {
                        Image(systemName: "minus")
                            .font(.headline.weight(.bold))
                            .frame(width: 36, height: 44)
                            .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    VStack(spacing: 0) {
                        Text(PlateCalculator.formatWeight(set.weight))
                            .font(.subheadline.weight(.bold).monospacedDigit())
                        Text("lb")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .frame(minWidth: 42)

                    Button {
                        set.weight += weightStep
                    } label: {
                        Image(systemName: "plus")
                            .font(.headline.weight(.bold))
                            .frame(width: 36, height: 44)
                            .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }

                Spacer(minLength: 2)

                // Reps stepper
                HStack(spacing: 4) {
                    Button {
                        set.reps = max(0, set.reps - 1)
                    } label: {
                        Image(systemName: "minus")
                            .font(.headline.weight(.bold))
                            .frame(width: 32, height: 44)
                            .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    VStack(spacing: 0) {
                        Text("\(set.reps)")
                            .font(.subheadline.weight(.bold).monospacedDigit())
                        Text("reps")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .frame(minWidth: 30)

                    Button {
                        set.reps += 1
                    } label: {
                        Image(systemName: "plus")
                            .font(.headline.weight(.bold))
                            .frame(width: 32, height: 44)
                            .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    set.isCompleted.toggle()
                    set.completedAt = set.isCompleted ? .now : nil
                    onCompleteToggle(set.isCompleted)
                } label: {
                    Image(systemName: set.isCompleted ? "checkmark.circle.fill" : "circle")
                        .font(.title2.weight(.semibold))
                        .frame(width: 40, height: 44)
                        .foregroundStyle(set.isCompleted ? .green : .secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 6)
        .background(
            set.isCompleted ? Color.green.opacity(0.08) : Color.clear,
            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
        )
    }
}
