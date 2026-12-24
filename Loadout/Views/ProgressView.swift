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

    @State private var selectedExercise: String = ""
    @State private var sessionToInspect: WorkoutSession?

    private struct WeeklyVolumePoint: Identifiable {
        let weekStart: Date
        let volume: Double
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
        let target = selectedExercise.isEmpty ? (availableExercises.first ?? "") : selectedExercise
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

    private var exportDocument: LoadoutExportDocument? {
        DataExporter.buildExportDocument(
            templates: templates,
            sessions: allSessions,
            macroEntries: macroEntries,
            savedMeals: savedMeals,
            dailyTargets: dailyTargets,
            habits: habits
        )
    }

    var body: some View {
        NavigationStack {
            List {
                if completedSessions.isEmpty {
                    Section {
                        VStack(spacing: 12) {
                            ContentUnavailableView(
                                "No Workouts Yet",
                                systemImage: "chart.bar.xaxis",
                                description: Text("Complete a workout to unlock weekly volume and estimated 1RM charts.")
                            )
                            Button("Load Demo History") {
                                SeedData.seedDemoWorkoutHistory(context: modelContext)
                            }
                            .buttonStyle(.bordered)
                            .tint(.orange)
                        }
                        .padding(.vertical, 8)
                    }
                } else {
                    Section("Weekly Working Volume (Excl. Warmups)") {
                        Chart(weeklyVolumeData) { point in
                            BarMark(
                                x: .value("Week", point.weekStart, unit: .weekOfYear),
                                y: .value("Volume", point.volume)
                            )
                            .foregroundStyle(Color.orange.gradient)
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
                    }

                    Section("Estimated 1RM (Epley)") {
                        if !availableExercises.isEmpty {
                            Picker("Exercise", selection: Binding(
                                get: { selectedExercise.isEmpty ? (availableExercises.first ?? "") : selectedExercise },
                                set: { selectedExercise = $0 }
                            )) {
                                ForEach(availableExercises, id: \.self) { name in
                                    Text(name).tag(name)
                                }
                            }

                            Chart(oneRMSeries) { point in
                                LineMark(
                                    x: .value("Date", point.date),
                                    y: .value("Est. 1RM", point.estimated1RM)
                                )
                                .foregroundStyle(.indigo)
                                .interpolationMethod(.catmullRom)

                                PointMark(
                                    x: .value("Date", point.date),
                                    y: .value("Est. 1RM", point.estimated1RM)
                                )
                                .foregroundStyle(.indigo)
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
                                .font(.subheadline.weight(.semibold))
                            }
                        }
                    }

                    Section("Session History") {
                        ForEach(completedSessions) { session in
                            Button {
                                sessionToInspect = session
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(session.name)
                                            .font(.headline)
                                            .foregroundStyle(.primary)
                                        Spacer()
                                        Text(session.completedAt ?? session.startedAt, format: .dateTime.month(.abbreviated).day().year())
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    HStack(spacing: 14) {
                                        Label("\(Int(session.totalWorkingVolume)) lb", systemImage: "scalemass.fill")
                                        Label("\(session.completedWorkingSetsCount) sets", systemImage: "checkmark.square")
                                    }
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    if !session.notes.isEmpty {
                                        Text(session.notes)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(2)
                                    }
                                }
                                .padding(.vertical, 2)
                            }
                        }
                        .onDelete { offsets in
                            for index in offsets {
                                modelContext.delete(completedSessions[index])
                            }
                            try? modelContext.save()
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
                                .foregroundStyle(.orange)
                        }
                    }
                    Text("All data is stored locally on your iPhone with zero cloud dependencies. Export JSON backups to Files before refreshing or reinstalling.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .contentMargins(.bottom, 90, for: .scrollContent)
            .navigationTitle("Progress")
            .sheet(item: $sessionToInspect) { session in
                SessionDetailSheet(session: session)
            }
        }
    }
}

private struct SessionDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    let session: WorkoutSession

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
                            .foregroundStyle(.secondary)
                    }
                }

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
                                    .background(Color.secondary.opacity(0.16), in: Capsule())
                                Spacer()
                                Text("\(PlateCalculator.formatWeight(set.weight)) lb × \(set.reps)")
                                    .font(.subheadline.monospacedDigit())
                                Image(systemName: set.isCompleted ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(set.isCompleted ? .green : .secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle(session.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
