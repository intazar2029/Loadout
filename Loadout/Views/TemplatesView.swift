import SwiftData
import SwiftUI

struct TemplatesView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WorkoutTemplate.createdAt) private var templates: [WorkoutTemplate]
    @Query(filter: #Predicate<WorkoutSession> { $0.isCompleted }, sort: \WorkoutSession.completedAt, order: .reverse)
    private var completedSessions: [WorkoutSession]
    @Query(filter: #Predicate<WorkoutSession> { !$0.isCompleted }, sort: \WorkoutSession.startedAt, order: .reverse)
    private var activeSessions: [WorkoutSession]

    @Binding var activeSessionToShow: WorkoutSession?

    @State private var showNewTemplateSheet = false
    @State private var templateToEdit: WorkoutTemplate?

    var body: some View {
        NavigationStack {
            List {
                if let active = activeSessions.first {
                    Section {
                        Button {
                            activeSessionToShow = active
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "play.circle.fill")
                                    .font(.title)
                                    .foregroundStyle(.orange)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Resume Active Workout")
                                        .font(.headline)
                                        .foregroundStyle(.primary)
                                    Text("\(active.name) · \(active.exercises.count) exercises")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundStyle(.tertiary)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }

                Section {
                    Button {
                        startEmptyWorkout()
                    } label: {
                        Label("Start Empty Workout", systemImage: "plus.circle.fill")
                            .font(.headline)
                            .foregroundStyle(.orange)
                    }
                }

                Section("Workout Templates") {
                    if templates.isEmpty {
                        ContentUnavailableView(
                            "No Templates",
                            systemImage: "list.bullet.clipboard",
                            description: Text("Create a reusable template for Push, Pull, Legs, or Upper/Lower.")
                        )
                    } else {
                        ForEach(templates) { template in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack(alignment: .top) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(template.name)
                                            .font(.headline)
                                        if !template.notes.isEmpty {
                                            Text(template.notes)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    Spacer()
                                    Button("Start") {
                                        startWorkout(from: template)
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .tint(.orange)
                                    .controlSize(.small)
                                }

                                let names = template.sortedExercises.map { $0.name }
                                if !names.isEmpty {
                                    Text(names.joined(separator: " · "))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(2)
                                }
                            }
                            .padding(.vertical, 4)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                templateToEdit = template
                            }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    modelContext.delete(template)
                                    try? modelContext.save()
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }
            .contentMargins(.bottom, 90, for: .scrollContent)
            .navigationTitle("Workout")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showNewTemplateSheet = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("New Template")
                }
            }
            .sheet(isPresented: $showNewTemplateSheet) {
                TemplateEditorSheet(template: nil)
            }
            .sheet(item: $templateToEdit) { template in
                TemplateEditorSheet(template: template)
            }
        }
    }

    private func startEmptyWorkout() {
        let session = WorkoutSession(name: "Freestyle Workout", startedAt: .now, isCompleted: false)
        modelContext.insert(session)
        try? modelContext.save()
        activeSessionToShow = session
    }

    private func startWorkout(from template: WorkoutTemplate) {
        let session = WorkoutSession(name: template.name, startedAt: .now, isCompleted: false)
        var createdExercises: [ExerciseLog] = []

        for (index, item) in template.sortedExercises.enumerated() {
            let log = ExerciseLog(
                name: item.name,
                orderIndex: index,
                restSeconds: item.defaultRestSeconds,
                supersetGroupId: item.supersetGroupId,
                session: session
            )

            let previous = latestExerciseLog(named: item.name)
            let previousSets = previous?.sortedSets ?? []

            var sets: [SetLog] = []
            for setIdx in 0..<max(1, item.defaultSets) {
                let matchingPrev = setIdx < previousSets.count ? previousSets[setIdx] : previousSets.last
                let set = SetLog(
                    orderIndex: setIdx,
                    weight: matchingPrev?.weight ?? 0,
                    reps: matchingPrev?.reps ?? item.defaultReps,
                    isCompleted: false,
                    tag: .working,
                    exercise: log
                )
                sets.append(set)
            }
            log.sets = sets
            createdExercises.append(log)
        }

        session.exercises = createdExercises
        modelContext.insert(session)
        try? modelContext.save()
        activeSessionToShow = session
    }

    private func latestExerciseLog(named name: String) -> ExerciseLog? {
        let target = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        for session in completedSessions {
            if let match = session.sortedExercises.first(where: {
                $0.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == target
            }) {
                return match
            }
        }
        return nil
    }
}

private struct TemplateEditorSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let template: WorkoutTemplate?

    @State private var name: String = ""
    @State private var notes: String = ""
    @State private var draftExercises: [DraftExercise] = []
    @State private var newExerciseName: String = ""
    @State private var newExerciseSets: Int = 3
    @State private var newExerciseReps: Int = 10
    @State private var newExerciseRest: Int = 90

    struct DraftExercise: Identifiable {
        let id = UUID()
        var name: String
        var defaultSets: Int
        var defaultReps: Int
        var defaultRestSeconds: Int
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Template") {
                    TextField("Name (e.g., Upper Body)", text: $name)
                    TextField("Notes (optional)", text: $notes)
                }

                Section("Exercises") {
                    ForEach($draftExercises) { $item in
                        VStack(alignment: .leading, spacing: 6) {
                            TextField("Exercise name", text: $item.name)
                                .font(.body.weight(.semibold))
                            HStack(spacing: 12) {
                                Stepper("\(item.defaultSets) sets", value: $item.defaultSets, in: 1...10)
                                    .font(.caption)
                                Stepper("\(item.defaultReps) reps", value: $item.defaultReps, in: 1...50)
                                    .font(.caption)
                            }
                            Stepper("Rest: \(item.defaultRestSeconds)s", value: $item.defaultRestSeconds, in: 15...300, step: 15)
                                .font(.caption)
                        }
                        .padding(.vertical, 2)
                    }
                    .onDelete { offsets in
                        draftExercises.remove(atOffsets: offsets)
                    }
                    .onMove { from, to in
                        draftExercises.move(fromOffsets: from, toOffset: to)
                    }
                }

                Section("Add Exercise") {
                    TextField("Exercise name", text: $newExerciseName)
                    Stepper("Sets: \(newExerciseSets)", value: $newExerciseSets, in: 1...10)
                    Stepper("Reps: \(newExerciseReps)", value: $newExerciseReps, in: 1...50)
                    Stepper("Rest: \(newExerciseRest)s", value: $newExerciseRest, in: 15...300, step: 15)
                    Button("Add to Template") {
                        let trimmed = newExerciseName.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else { return }
                        draftExercises.append(
                            DraftExercise(
                                name: trimmed,
                                defaultSets: newExerciseSets,
                                defaultReps: newExerciseReps,
                                defaultRestSeconds: newExerciseRest
                            )
                        )
                        newExerciseName = ""
                    }
                    .disabled(newExerciseName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .navigationTitle(template == nil ? "New Template" : "Edit Template")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveTemplate()
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                guard let template else { return }
                name = template.name
                notes = template.notes
                draftExercises = template.sortedExercises.map {
                    DraftExercise(
                        name: $0.name,
                        defaultSets: $0.defaultSets,
                        defaultReps: $0.defaultReps,
                        defaultRestSeconds: $0.defaultRestSeconds
                    )
                }
            }
        }
    }

    private func saveTemplate() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }

        let target: WorkoutTemplate
        if let existing = template {
            target = existing
            target.name = trimmedName
            target.notes = notes
            for old in existing.exercises {
                modelContext.delete(old)
            }
            target.exercises = []
        } else {
            target = WorkoutTemplate(name: trimmedName, notes: notes)
            modelContext.insert(target)
        }

        let newExercises = draftExercises.enumerated().map { index, item in
            TemplateExercise(
                name: item.name,
                orderIndex: index,
                defaultSets: item.defaultSets,
                defaultReps: item.defaultReps,
                defaultRestSeconds: item.defaultRestSeconds,
                template: target
            )
        }
        target.exercises = newExercises
        try? modelContext.save()
    }
}
