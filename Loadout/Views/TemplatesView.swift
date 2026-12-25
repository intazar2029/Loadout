import SwiftData
import SwiftUI

struct TemplatesView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(LiveActivityManager.self) private var timerManager
    @Query(sort: \WorkoutTemplate.createdAt) private var templates: [WorkoutTemplate]
    @Query(filter: #Predicate<WorkoutSession> { $0.isCompleted }, sort: \WorkoutSession.completedAt, order: .reverse)
    private var completedSessions: [WorkoutSession]
    @Query(filter: #Predicate<WorkoutSession> { !$0.isCompleted }, sort: \WorkoutSession.startedAt, order: .reverse)
    private var activeSessions: [WorkoutSession]
    @Query(sort: \CardioLog.performedAt, order: .reverse)
    private var cardioLogs: [CardioLog]

    @Binding var activeSessionToShow: WorkoutSession?

    @State private var showNewTemplateSheet = false
    @State private var templateToEdit: WorkoutTemplate?
    @State private var sessionToDiscard: WorkoutSession?
    @State private var templateToDelete: WorkoutTemplate?
    @State private var showLogCardio = false
    @State private var cardioToEdit: CardioLog?

    var body: some View {
        NavigationStack {
            List {
                if let active = activeSessions.first {
                    Section {
                        HStack(spacing: 12) {
                            Button {
                                activeSessionToShow = active
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: "play.circle.fill")
                                        .font(.title)
                                        .foregroundStyle(LoadoutTheme.crimson)
                                        .shadow(color: LoadoutTheme.crimson.opacity(0.6), radius: 6)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("RESUME ACTIVE WORKOUT")
                                            .font(.caption.weight(.heavy))
                                            .tracking(1.0)
                                            .foregroundStyle(LoadoutTheme.pulseRed)
                                        Text("\(active.name) · \(active.exercises.count) exercises")
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.white)
                                    }
                                    Spacer()
                                }
                            }
                            .buttonStyle(.plain)

                            Button {
                                sessionToDiscard = active
                            } label: {
                                Image(systemName: "trash.fill")
                                    .font(.subheadline)
                                    .foregroundStyle(LoadoutTheme.pulseRed)
                                    .padding(9)
                                    .background(LoadoutTheme.crimson.opacity(0.18), in: Circle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Discard Active Workout")
                        }
                        .padding(.vertical, 4)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                sessionToDiscard = active
                            } label: {
                                Label("Discard", systemImage: "trash")
                            }
                        }
                        .listRowBackground(LoadoutTheme.elevated)
                    }
                }

                Section {
                    Button {
                        startEmptyWorkout()
                    } label: {
                        Label("START EMPTY WORKOUT", systemImage: "plus.circle.fill")
                            .font(.subheadline.weight(.heavy))
                            .tracking(0.8)
                            .foregroundStyle(LoadoutTheme.crimson)
                    }
                    .listRowBackground(LoadoutTheme.surface)

                    Button {
                        showLogCardio = true
                    } label: {
                        Label("LOG CARDIO SESSION", systemImage: "figure.run")
                            .font(.subheadline.weight(.heavy))
                            .tracking(0.8)
                            .foregroundStyle(LoadoutTheme.cyberCyan)
                    }
                    .listRowBackground(LoadoutTheme.surface)
                }

                if !cardioLogs.isEmpty {
                    Section("Recent Cardio") {
                        ForEach(cardioLogs.prefix(3)) { log in
                            Button {
                                cardioToEdit = log
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: log.activity.systemImage)
                                        .font(.title3.weight(.semibold))
                                        .foregroundStyle(LoadoutTheme.cyberCyan)
                                        .frame(width: 28)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(log.activity.displayName)
                                            .font(.body.weight(.bold))
                                            .foregroundStyle(.white)
                                        HStack(spacing: 8) {
                                            Text(log.formattedDuration)
                                            if let dist = log.formattedDistance {
                                                Text("· \(dist)")
                                            }
                                            if let pace = log.paceOrSpeedLabel {
                                                Text("· \(pace)")
                                            }
                                        }
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(.white.opacity(0.6))
                                    }

                                    Spacer()

                                    VStack(alignment: .trailing, spacing: 2) {
                                        Text(log.performedAt, format: .dateTime.month(.abbreviated).day())
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(LoadoutTheme.cyberCyan)
                                        if log.caloriesBurned > 0 {
                                            Text("\(log.caloriesBurned) kcal")
                                                .font(.caption2.monospacedDigit())
                                                .foregroundStyle(.white.opacity(0.5))
                                        }
                                    }
                                }
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    modelContext.delete(log)
                                    try? modelContext.save()
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                            .contextMenu {
                                Button {
                                    cardioToEdit = log
                                } label: {
                                    Label("Edit Cardio", systemImage: "pencil")
                                }
                                Button(role: .destructive) {
                                    modelContext.delete(log)
                                    try? modelContext.save()
                                } label: {
                                    Label("Delete Cardio", systemImage: "trash")
                                }
                            }
                            .listRowBackground(LoadoutTheme.surface)
                        }
                    }
                }

                Section("Workout Templates") {
                    if templates.isEmpty {
                        ContentUnavailableView(
                            "No Templates",
                            systemImage: "list.bullet.clipboard",
                            description: Text("Create a reusable template for Push, Pull, Legs, or Upper/Lower.")
                        )
                        .listRowBackground(LoadoutTheme.surface)
                    } else {
                        ForEach(templates) { template in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack(alignment: .top) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(template.name)
                                            .font(.headline.weight(.bold))
                                            .foregroundStyle(.white)
                                        if !template.notes.isEmpty {
                                            Text(template.notes)
                                                .font(.caption)
                                                .foregroundStyle(.white.opacity(0.55))
                                        }
                                    }
                                    Spacer()
                                    Button("START") {
                                        startWorkout(from: template)
                                    }
                                    .font(.caption.weight(.heavy))
                                    .buttonStyle(.borderedProminent)
                                    .tint(LoadoutTheme.crimson)
                                    .controlSize(.small)
                                }

                                let names = template.sortedExercises.map { $0.name }
                                if !names.isEmpty {
                                    Text(names.joined(separator: " · "))
                                        .font(.caption)
                                        .foregroundStyle(.white.opacity(0.6))
                                        .lineLimit(2)
                                }
                            }
                            .padding(.vertical, 4)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                templateToEdit = template
                            }
                            .contextMenu {
                                Button {
                                    startWorkout(from: template)
                                } label: {
                                    Label("Start Workout", systemImage: "play.fill")
                                }
                                Button {
                                    templateToEdit = template
                                } label: {
                                    Label("Edit Template", systemImage: "pencil")
                                }
                                Button(role: .destructive) {
                                    templateToDelete = template
                                } label: {
                                    Label("Delete Template", systemImage: "trash")
                                }
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    modelContext.delete(template)
                                    try? modelContext.save()
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                            .listRowBackground(LoadoutTheme.surface)
                        }
                    }
                }
            }
            .tacticalListStyle()
            .contentMargins(.bottom, 90, for: .scrollContent)
            .navigationTitle("WORKOUT")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showNewTemplateSheet = true
                    } label: {
                        Image(systemName: "plus")
                            .foregroundStyle(LoadoutTheme.crimson)
                    }
                    .accessibilityLabel("New Template")
                }
            }
            .sheet(isPresented: $showNewTemplateSheet) {
                TemplateEditorSheet(template: nil)
                    .preferredColorScheme(.dark)
            }
            .sheet(item: $templateToEdit) { template in
                TemplateEditorSheet(template: template)
                    .preferredColorScheme(.dark)
            }
            .sheet(isPresented: $showLogCardio) {
                LogCardioSheet()
                    .preferredColorScheme(.dark)
            }
            .sheet(item: $cardioToEdit) { log in
                LogCardioSheet(existing: log)
                    .preferredColorScheme(.dark)
            }
            .alert("Discard Active Workout?", isPresented: Binding(
                get: { sessionToDiscard != nil },
                set: { if !$0 { sessionToDiscard = nil } }
            )) {
                Button("Cancel", role: .cancel) { sessionToDiscard = nil }
                Button("Discard", role: .destructive) {
                    if let target = sessionToDiscard {
                        if activeSessionToShow?.id == target.id {
                            activeSessionToShow = nil
                        }
                        timerManager.skipTimer()
                        modelContext.delete(target)
                        try? modelContext.save()
                    }
                    sessionToDiscard = nil
                }
            } message: {
                Text("This removes \"\(sessionToDiscard?.name ?? "this workout")\" and any sets logged in it.")
            }
            .alert("Delete Template?", isPresented: Binding(
                get: { templateToDelete != nil },
                set: { if !$0 { templateToDelete = nil } }
            )) {
                Button("Cancel", role: .cancel) { templateToDelete = nil }
                Button("Delete", role: .destructive) {
                    if let target = templateToDelete {
                        modelContext.delete(target)
                        try? modelContext.save()
                    }
                    templateToDelete = nil
                }
            } message: {
                Text("Delete \"\(templateToDelete?.name ?? "this template")\"? Past logged workouts will be kept.")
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
    @State private var showDeleteConfirm = false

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

                if template != nil {
                    Section {
                        Button(role: .destructive) {
                            showDeleteConfirm = true
                        } label: {
                            Label("Delete Template", systemImage: "trash")
                                .frame(maxWidth: .infinity)
                        }
                    }
                }
            }
            .tacticalListStyle()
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
            .alert("Delete Template?", isPresented: $showDeleteConfirm) {
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) {
                    if let template {
                        modelContext.delete(template)
                        try? modelContext.save()
                    }
                    dismiss()
                }
            } message: {
                Text("Past logged workouts will remain in your history.")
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
