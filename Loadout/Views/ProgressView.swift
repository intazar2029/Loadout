import Charts
import SwiftData
import SwiftUI

struct AnalyticsProgressView: View {
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \WorkoutTemplate.createdAt) private var templates: [WorkoutTemplate]
    @Query(filter: #Predicate<WorkoutSession> { $0.isCompleted }, sort: \WorkoutSession.completedAt, order: .reverse)
    private var completedSessions: [WorkoutSession]
    @Query private var allSessions: [WorkoutSession]
    @Query private var macroEntries: [MacroLogEntry]
    @Query private var savedMeals: [SavedMeal]
    @Query private var dailyTargets: [DailyTargets]
    @Query private var habits: [HabitItem]
    @Query(sort: \CardioLog.performedAt, order: .reverse) private var cardioLogs: [CardioLog]

    @State private var selectedExercise: String = ""
    @State private var sessionToInspect: WorkoutSession?
    @State private var sessionToDelete: WorkoutSession?
    @State private var showClearAllConfirm = false
    @State private var cardioToEdit: CardioLog?
    @State private var showClearCardioConfirm = false
    @State private var showLogCardio = false

    private struct WeeklyVolumePoint: Identifiable {
        let weekStart: Date
        let volume: Double
        var id: Date { weekStart }
    }

    private struct WeeklyCardioPoint: Identifiable {
        let weekStart: Date
        let minutes: Double
        var id: Date { weekStart }
    }

    private struct OneRMPoint: Identifiable {
        let date: Date
        let estimated1RM: Double
        var id: Date { date }
    }

    private var availableExercises: [String] {
        var seen = Set<String>()
        var result: [String] = []
        for session in completedSessions {
            for ex in session.sortedExercises {
                let key = ex.name.trimmingCharacters(in: .whitespacesAndNewlines)
                if !key.isEmpty && ex.bestEstimated1RM > 0 && seen.insert(key).inserted {
                    result.append(key)
                }
            }
        }
        return result.sorted()
    }

    private var activeExercise: String {
        if availableExercises.contains(selectedExercise) {
            return selectedExercise
        }
        return availableExercises.first ?? ""
    }

    private var weeklyVolumeData: [WeeklyVolumePoint] {
        let calendar = Calendar.current
        guard let currentWeek = calendar.dateInterval(of: .weekOfYear, for: .now)?.start else {
            return []
        }

        var buckets: [Date: Double] = [:]
        for offset in (0..<8).reversed() {
            if let week = calendar.date(byAdding: .weekOfYear, value: -offset, to: currentWeek) {
                buckets[week] = 0
            }
        }

        for session in completedSessions {
            let date = session.completedAt ?? session.startedAt
            if let weekStart = calendar.dateInterval(of: .weekOfYear, for: date)?.start,
               buckets[weekStart] != nil {
                buckets[weekStart, default: 0] += session.totalWorkingVolume
            }
        }

        return buckets.keys.sorted().map { WeeklyVolumePoint(weekStart: $0, volume: buckets[$0] ?? 0) }
    }

    private var oneRMSeries: [OneRMPoint] {
        let target = activeExercise
        guard !target.isEmpty else { return [] }

        return completedSessions.reversed().compactMap { session in
            let best = session.sortedExercises
                .filter { $0.name.trimmingCharacters(in: .whitespacesAndNewlines) == target }
                .map(\.bestEstimated1RM)
                .max() ?? 0
            guard best > 0 else { return nil }
            return OneRMPoint(date: session.completedAt ?? session.startedAt, estimated1RM: best)
        }
    }

    private var weeklyCardioData: [WeeklyCardioPoint] {
        let calendar = Calendar.current
        guard let currentWeek = calendar.dateInterval(of: .weekOfYear, for: .now)?.start else {
            return []
        }

        var buckets: [Date: Double] = [:]
        for offset in (0..<8).reversed() {
            if let week = calendar.date(byAdding: .weekOfYear, value: -offset, to: currentWeek) {
                buckets[week] = 0
            }
        }

        for log in cardioLogs {
            if let weekStart = calendar.dateInterval(of: .weekOfYear, for: log.performedAt)?.start,
               buckets[weekStart] != nil {
                buckets[weekStart, default: 0] += log.durationMinutes
            }
        }

        return buckets.keys.sorted().map { WeeklyCardioPoint(weekStart: $0, minutes: buckets[$0] ?? 0) }
    }

    private var exportDocument: LoadoutExportDocument? {
        DataExporter.buildExportDocument(
            templates: templates,
            sessions: allSessions,
            macroEntries: macroEntries,
            savedMeals: savedMeals,
            dailyTargets: dailyTargets,
            habits: habits,
            cardioLogs: cardioLogs
        )
    }

    var body: some View {
        NavigationStack {
            List {
                if completedSessions.isEmpty && cardioLogs.isEmpty {
                    Section {
                        VStack(spacing: 12) {
                            ContentUnavailableView(
                                "No Workouts Yet",
                                systemImage: "waveform.path.ecg",
                                description: Text("Complete a lifting or cardio session to unlock analytics charts.")
                            )
                            HStack(spacing: 10) {
                                Button("LOAD DEMO HISTORY") {
                                    SeedData.seedDemoWorkoutHistory(context: modelContext)
                                }
                                .font(.caption.weight(.heavy))
                                .buttonStyle(.bordered)
                                .tint(LoadoutTheme.crimson)

                                Button("LOG CARDIO") {
                                    showLogCardio = true
                                }
                                .font(.caption.weight(.heavy))
                                .buttonStyle(.bordered)
                                .tint(LoadoutTheme.cyberCyan)
                            }
                        }
                        .padding(.vertical, 8)
                        .listRowBackground(LoadoutTheme.surface)
                    }
                }

                if !completedSessions.isEmpty {
                    Section("Weekly Working Volume (Excl. Warmups)") {
                        Chart(weeklyVolumeData) { point in
                            BarMark(
                                x: .value("Week", point.weekStart, unit: .weekOfYear),
                                y: .value("Volume", point.volume)
                            )
                            .foregroundStyle(LoadoutTheme.crimsonGradient)
                            .cornerRadius(6)
                        }
                        .chartYAxis {
                            AxisMarks(position: .leading)
                        }
                        .chartXAxis {
                            AxisMarks(values: .stride(by: .weekOfYear, count: 2)) { _ in
                                AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                            }
                        }
                        .frame(height: 200)
                        .padding(.vertical, 8)
                        .listRowBackground(LoadoutTheme.surface)
                    }

                    Section("Estimated 1RM (Epley)") {
                        if !availableExercises.isEmpty {
                            Picker("Exercise", selection: Binding(
                                get: { activeExercise },
                                set: { selectedExercise = $0 }
                            )) {
                                ForEach(availableExercises, id: \.self) { name in
                                    Text(name).tag(name)
                                }
                            }

                            Chart(oneRMSeries) { point in
                                AreaMark(
                                    x: .value("Date", point.date),
                                    y: .value("Est. 1RM", point.estimated1RM)
                                )
                                .foregroundStyle(
                                    LinearGradient(
                                        colors: [LoadoutTheme.crimson.opacity(0.32), LoadoutTheme.crimson.opacity(0.0)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .interpolationMethod(.catmullRom)

                                LineMark(
                                    x: .value("Date", point.date),
                                    y: .value("Est. 1RM", point.estimated1RM)
                                )
                                .foregroundStyle(LoadoutTheme.pulseRed)
                                .lineStyle(StrokeStyle(lineWidth: 2.5))
                                .interpolationMethod(.catmullRom)

                                PointMark(
                                    x: .value("Date", point.date),
                                    y: .value("Est. 1RM", point.estimated1RM)
                                )
                                .foregroundStyle(.white)
                                .symbolSize(45)
                            }
                            .chartYAxis {
                                AxisMarks(position: .leading)
                            }
                            .frame(height: 200)
                            .padding(.vertical, 8)

                            if let latest = oneRMSeries.last {
                                LabeledContent(
                                    "Current Est. 1RM",
                                    value: "\(PlateCalculator.formatWeight(latest.estimated1RM)) lb"
                                )
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(LoadoutTheme.pulseRed)
                            }
                        }
                    }
                    .listRowBackground(LoadoutTheme.surface)

                    Section {
                        ForEach(completedSessions) { session in
                            Button {
                                sessionToInspect = session
                            } label: {
                                VStack(alignment: .leading, spacing: 5) {
                                    HStack {
                                        Text(session.name)
                                            .font(.headline.weight(.bold))
                                            .foregroundStyle(.white)
                                        Spacer()
                                        Text(session.completedAt ?? session.startedAt, format: .dateTime.month(.abbreviated).day().year())
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(LoadoutTheme.pulseRed)
                                    }
                                    HStack(spacing: 14) {
                                        Label("\(Int(session.totalWorkingVolume)) lb", systemImage: "scalemass.fill")
                                        Label("\(session.completedWorkingSetsCount) sets", systemImage: "checkmark.square")
                                    }
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.6))
                                    if !session.notes.isEmpty {
                                        Text(session.notes)
                                            .font(.caption)
                                            .foregroundStyle(.white.opacity(0.5))
                                            .lineLimit(2)
                                    }
                                }
                                .padding(.vertical, 2)
                            }
                            .contextMenu {
                                Button(role: .destructive) {
                                    sessionToDelete = session
                                } label: {
                                    Label("Delete Workout", systemImage: "trash")
                                }
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    modelContext.delete(session)
                                    try? modelContext.save()
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                            .listRowBackground(LoadoutTheme.surface)
                        }
                    } header: {
                        HStack {
                            Text("Session History")
                            Spacer()
                            Button("Clear All", role: .destructive) {
                                showClearAllConfirm = true
                            }
                            .font(.caption.weight(.bold))
                            .textCase(nil)
                        }
                    }
                }

                if !cardioLogs.isEmpty {
                    Section("Weekly Cardio (Minutes)") {
                        Chart(weeklyCardioData) { point in
                            BarMark(
                                x: .value("Week", point.weekStart, unit: .weekOfYear),
                                y: .value("Minutes", point.minutes)
                            )
                            .foregroundStyle(LoadoutTheme.cyberCyan.gradient)
                            .cornerRadius(6)
                        }
                        .chartYAxis {
                            AxisMarks(position: .leading)
                        }
                        .chartXAxis {
                            AxisMarks(values: .stride(by: .weekOfYear, count: 2)) { _ in
                                AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                            }
                        }
                        .frame(height: 180)
                        .padding(.vertical, 8)
                        .listRowBackground(LoadoutTheme.surface)
                    }

                    Section {
                        ForEach(cardioLogs) { log in
                            Button {
                                cardioToEdit = log
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: log.activity.systemImage)
                                        .font(.title3.weight(.semibold))
                                        .foregroundStyle(LoadoutTheme.cyberCyan)
                                        .frame(width: 28)

                                    VStack(alignment: .leading, spacing: 3) {
                                        HStack {
                                            Text(log.activity.displayName)
                                                .font(.headline.weight(.bold))
                                                .foregroundStyle(.white)
                                            Spacer()
                                            Text(log.performedAt, format: .dateTime.month(.abbreviated).day().year())
                                                .font(.caption.weight(.semibold))
                                                .foregroundStyle(LoadoutTheme.cyberCyan)
                                        }
                                        HStack(spacing: 10) {
                                            Text(log.formattedDuration)
                                            if let dist = log.formattedDistance {
                                                Text("· \(dist)")
                                            }
                                            if let pace = log.paceOrSpeedLabel {
                                                Text("· \(pace)")
                                            }
                                            if log.caloriesBurned > 0 {
                                                Text("· \(log.caloriesBurned) kcal")
                                            }
                                            if log.averageHeartRate > 0 {
                                                Text("· \(log.averageHeartRate) bpm")
                                            }
                                        }
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(.white.opacity(0.6))
                                        if !log.notes.isEmpty {
                                            Text(log.notes)
                                                .font(.caption)
                                                .foregroundStyle(.white.opacity(0.5))
                                                .lineLimit(2)
                                        }
                                    }
                                }
                                .padding(.vertical, 2)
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
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    modelContext.delete(log)
                                    try? modelContext.save()
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                            .listRowBackground(LoadoutTheme.surface)
                        }
                    } header: {
                        HStack {
                            Text("Cardio History")
                            Spacer()
                            Button("Clear All", role: .destructive) {
                                showClearCardioConfirm = true
                            }
                            .font(.caption.weight(.bold))
                            .textCase(nil)
                        }
                    }
                }

                Section("Data Safety & Backup") {
                    if let doc = exportDocument {
                        ShareLink(
                            item: doc,
                            preview: SharePreview(doc.filename, image: Image(systemName: "doc.text"))
                        ) {
                            Label("Export All Data as JSON", systemImage: "square.and.arrow.up")
                                .font(.headline)
                                .foregroundStyle(LoadoutTheme.crimson)
                        }
                    }
                    Text("All data is stored locally on your iPhone with zero cloud dependencies. Export JSON backups to Files before refreshing or reinstalling.")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.55))
                }
                .listRowBackground(LoadoutTheme.surface)
            }
            .tacticalListStyle()
            .contentMargins(.bottom, 90, for: .scrollContent)
            .navigationTitle("PROGRESS")
            .sheet(item: $sessionToInspect) { session in
                SessionDetailSheet(session: session)
                    .preferredColorScheme(.dark)
            }
            .sheet(item: $cardioToEdit) { log in
                LogCardioSheet(existing: log)
                    .preferredColorScheme(.dark)
            }
            .sheet(isPresented: $showLogCardio) {
                LogCardioSheet()
                    .preferredColorScheme(.dark)
            }
            .alert("Clear All Cardio History?", isPresented: $showClearCardioConfirm) {
                Button("Cancel", role: .cancel) {}
                Button("Delete All", role: .destructive) {
                    for log in cardioLogs {
                        modelContext.delete(log)
                    }
                    try? modelContext.save()
                }
            } message: {
                Text("This permanently deletes all \(cardioLogs.count) cardio sessions.")
            }
            .alert("Delete Workout?", isPresented: Binding(
                get: { sessionToDelete != nil },
                set: { if !$0 { sessionToDelete = nil } }
            )) {
                Button("Cancel", role: .cancel) { sessionToDelete = nil }
                Button("Delete", role: .destructive) {
                    if let target = sessionToDelete {
                        modelContext.delete(target)
                        try? modelContext.save()
                    }
                    sessionToDelete = nil
                }
            } message: {
                Text("This permanently deletes \"\(sessionToDelete?.name ?? "this workout")\" and all logged sets.")
            }
            .alert("Clear All Workout History?", isPresented: $showClearAllConfirm) {
                Button("Cancel", role: .cancel) {}
                Button("Delete All", role: .destructive) {
                    for session in completedSessions {
                        modelContext.delete(session)
                    }
                    try? modelContext.save()
                    selectedExercise = ""
                }
            } message: {
                Text("This permanently deletes all \(completedSessions.count) completed workouts. Templates, macros, and habits will be kept.")
            }
        }
    }
}

private struct SessionDetailSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    let session: WorkoutSession

    @State private var showDeleteConfirm = false

    var body: some View {
        NavigationStack {
            List {
                Section("Summary") {
                    LabeledContent("Date", value: (session.completedAt ?? session.startedAt).formatted(date: .abbreviated, time: .shortened))
                    LabeledContent("Working Volume", value: "\(Int(session.totalWorkingVolume)) lb")
                    LabeledContent("Working Sets", value: "\(session.completedWorkingSetsCount)")
                    if !session.notes.isEmpty {
                        Text(session.notes)
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.65))
                    }
                }
                .listRowBackground(LoadoutTheme.surface)

                ForEach(session.sortedExercises) { exercise in
                    Section(exercise.name) {
                        ForEach(Array(exercise.sortedSets.enumerated()), id: \.element.id) { index, set in
                            HStack {
                                Text("Set \(index + 1)")
                                    .font(.subheadline.weight(.medium))
                                Text(set.tag.displayName)
                                    .font(.caption2.weight(.bold))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(LoadoutTheme.crimson.opacity(0.18), in: Capsule())
                                    .foregroundStyle(LoadoutTheme.pulseRed)
                                Spacer()
                                Text("\(PlateCalculator.formatWeight(set.weight)) lb × \(set.reps)")
                                    .font(.subheadline.monospacedDigit())
                                Image(systemName: set.isCompleted ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(set.isCompleted ? LoadoutTheme.signalGreen : .secondary)
                            }
                        }
                    }
                    .listRowBackground(LoadoutTheme.surface)
                }

                Section {
                    Button(role: .destructive) {
                        showDeleteConfirm = true
                    } label: {
                        Label("Delete Workout", systemImage: "trash.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                }
                .listRowBackground(LoadoutTheme.surface)
            }
            .tacticalListStyle()
            .navigationTitle(session.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(role: .destructive) {
                        showDeleteConfirm = true
                    } label: {
                        Image(systemName: "trash")
                            .foregroundStyle(LoadoutTheme.pulseRed)
                    }
                    .accessibilityLabel("Delete Workout")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .alert("Delete Workout?", isPresented: $showDeleteConfirm) {
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) {
                    modelContext.delete(session)
                    try? modelContext.save()
                    dismiss()
                }
            } message: {
                Text("This permanently deletes \"\(session.name)\" and all logged sets.")
            }
        }
    }
}
