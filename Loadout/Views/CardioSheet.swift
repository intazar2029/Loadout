import SwiftData
import SwiftUI

struct LogCardioSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let existing: CardioLog?

    @State private var activity: CardioActivity = .running
    @State private var minutesText: String = "30"
    @State private var secondsText: String = "00"
    @State private var distanceText: String = ""
    @State private var caloriesText: String = ""
    @State private var heartRateText: String = ""
    @State private var notes: String = ""
    @State private var performedAt: Date = .now

    // Live stopwatch state
    @State private var isStopwatchRunning = false
    @State private var stopwatchStart: Date?
    @State private var accumulatedSeconds: Int = 0
    @State private var showDeleteConfirm = false

    private let quickMinutes = [15, 20, 30, 45, 60]

    init(existing: CardioLog? = nil) {
        self.existing = existing
    }

    private var parsedDurationSeconds: Int {
        let mins = Int(minutesText) ?? 0
        let secs = Int(secondsText) ?? 0
        return max(0, mins * 60 + secs)
    }

    private var parsedDistance: Double {
        let normalized = distanceText.replacingOccurrences(of: ",", with: ".")
        return max(0, Double(normalized) ?? 0)
    }

    private var parsedCalories: Int {
        max(0, Int(caloriesText) ?? 0)
    }

    private var parsedHeartRate: Int {
        max(0, Int(heartRateText) ?? 0)
    }

    private var pacePreview: String? {
        CardioLog.formatPaceOrSpeed(
            activity: activity,
            durationSeconds: parsedDurationSeconds,
            distanceMiles: parsedDistance
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5), spacing: 8) {
                        ForEach(CardioActivity.allCases) { item in
                            let selected = activity == item
                            Button {
                                activity = item
                            } label: {
                                VStack(spacing: 5) {
                                    Image(systemName: item.systemImage)
                                        .font(.title3.weight(.semibold))
                                    Text(item.displayName)
                                        .font(.system(size: 10, weight: .bold))
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.75)
                                }
                                .frame(maxWidth: .infinity, minHeight: 58)
                                .background(
                                    selected ? LoadoutTheme.cyberCyan.opacity(0.20) : Color.white.opacity(0.05),
                                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(
                                            selected ? LoadoutTheme.cyberCyan : Color.white.opacity(0.08),
                                            lineWidth: selected ? 1.4 : 0.75
                                        )
                                )
                                .foregroundStyle(selected ? LoadoutTheme.cyberCyan : .white.opacity(0.8))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                    .listRowBackground(LoadoutTheme.surface)
                } header: {
                    Text("Activity")
                }

                if existing == nil {
                    Section("Live Stopwatch") {
                        TimelineView(.periodic(from: .now, by: 1)) { context in
                            let liveElapsed = accumulatedSeconds + (stopwatchStart.map { max(0, Int(context.date.timeIntervalSince($0))) } ?? 0)
                            VStack(spacing: 12) {
                                Text(CardioLog.formatDuration(liveElapsed))
                                    .font(.system(size: 38, weight: .heavy, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(isStopwatchRunning ? LoadoutTheme.cyberCyan : .white)
                                    .shadow(color: isStopwatchRunning ? LoadoutTheme.cyberCyan.opacity(0.55) : .clear, radius: 8)

                                HStack(spacing: 10) {
                                    Button {
                                        toggleStopwatch(now: context.date)
                                    } label: {
                                        Label(isStopwatchRunning ? "Pause" : (liveElapsed > 0 ? "Resume" : "Start"), systemImage: isStopwatchRunning ? "pause.fill" : "play.fill")
                                            .font(.subheadline.weight(.bold))
                                            .frame(maxWidth: .infinity)
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .tint(isStopwatchRunning ? LoadoutTheme.crimson : LoadoutTheme.cyberCyan)

                                    if liveElapsed > 0 {
                                        Button("Use Time") {
                                            stopAndApplyStopwatch(now: context.date)
                                        }
                                        .font(.subheadline.weight(.bold))
                                        .buttonStyle(.bordered)
                                        .tint(LoadoutTheme.signalGreen)

                                        Button {
                                            resetStopwatch()
                                        } label: {
                                            Image(systemName: "arrow.counterclockwise")
                                                .font(.subheadline.weight(.bold))
                                        }
                                        .buttonStyle(.bordered)
                                        .tint(.white.opacity(0.75))
                                        .accessibilityLabel("Reset Stopwatch")
                                    }
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                        }
                        .listRowBackground(LoadoutTheme.surface)
                    }
                }

                Section("Duration") {
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("MINUTES")
                                .font(.system(size: 9, weight: .bold))
                                .tracking(0.8)
                                .foregroundStyle(.white.opacity(0.5))
                            TextField("30", text: $minutesText)
                                .keyboardType(.numberPad)
                                .font(.title3.weight(.bold).monospacedDigit())
                                .padding(8)
                                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }

                        Text(":")
                            .font(.title2.weight(.bold))
                            .padding(.top, 12)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("SECONDS")
                                .font(.system(size: 9, weight: .bold))
                                .tracking(0.8)
                                .foregroundStyle(.white.opacity(0.5))
                            TextField("00", text: $secondsText)
                                .keyboardType(.numberPad)
                                .font(.title3.weight(.bold).monospacedDigit())
                                .padding(8)
                                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                    }
                    .listRowBackground(LoadoutTheme.surface)

                    HStack(spacing: 8) {
                        ForEach(quickMinutes, id: \.self) { mins in
                            Button("\(mins)m") {
                                KeyboardHelper.dismiss()
                                minutesText = "\(mins)"
                                secondsText = "00"
                            }
                            .font(.caption.weight(.bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(
                                Int(minutesText) == mins && (Int(secondsText) ?? 0) == 0
                                ? LoadoutTheme.cyberCyan.opacity(0.22)
                                : Color.white.opacity(0.06),
                                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                            )
                            .foregroundStyle(
                                Int(minutesText) == mins && (Int(secondsText) ?? 0) == 0
                                ? LoadoutTheme.cyberCyan : .white
                            )
                            .buttonStyle(.plain)
                        }
                    }
                    .listRowBackground(LoadoutTheme.surface)
                }

                Section("Telemetry (Optional)") {
                    if activity.supportsDistance {
                        HStack {
                            Label("Distance (mi)", systemImage: "point.topleft.down.curvedto.point.bottomright.up")
                            Spacer()
                            TextField("0.00", text: $distanceText)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                                .font(.body.weight(.semibold).monospacedDigit())
                                .frame(width: 90)
                        }
                        .listRowBackground(LoadoutTheme.surface)
                    }

                    if let pacePreview {
                        LabeledContent(
                            activity.usesSpeedInsteadOfPace ? "Est. Speed" : "Est. Pace",
                            value: pacePreview
                        )
                        .font(.subheadline.weight(.bold).monospacedDigit())
                        .foregroundStyle(LoadoutTheme.cyberCyan)
                        .listRowBackground(LoadoutTheme.surface)
                    }

                    HStack {
                        Label("Calories Burned", systemImage: "flame.fill")
                        Spacer()
                        TextField("0", text: $caloriesText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .font(.body.weight(.semibold).monospacedDigit())
                            .frame(width: 90)
                    }
                    .listRowBackground(LoadoutTheme.surface)

                    HStack {
                        Label("Avg Heart Rate (bpm)", systemImage: "heart.fill")
                        Spacer()
                        TextField("0", text: $heartRateText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .font(.body.weight(.semibold).monospacedDigit())
                            .frame(width: 90)
                    }
                    .listRowBackground(LoadoutTheme.surface)

                    DatePicker("Date", selection: $performedAt, displayedComponents: [.date, .hourAndMinute])
                        .listRowBackground(LoadoutTheme.surface)
                }

                Section("Notes") {
                    TextField("Interval splits, incline, how it felt...", text: $notes, axis: .vertical)
                        .lineLimit(2...5)
                        .listRowBackground(LoadoutTheme.surface)
                }

                if existing != nil {
                    Section {
                        Button(role: .destructive) {
                            showDeleteConfirm = true
                        } label: {
                            Label("Delete Cardio Session", systemImage: "trash.fill")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                        }
                        .listRowBackground(LoadoutTheme.surface)
                    }
                }
            }
            .tacticalListStyle()
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(existing == nil ? "Log Cardio" : "Edit Cardio")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveCardio()
                        dismiss()
                    }
                    .fontWeight(.bold)
                    .foregroundStyle(LoadoutTheme.cyberCyan)
                    .disabled(totalDurationIncludingStopwatch() <= 0)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        KeyboardHelper.dismiss()
                    }
                    .fontWeight(.bold)
                    .foregroundStyle(LoadoutTheme.cyberCyan)
                }
            }
            .alert("Delete Cardio Session?", isPresented: $showDeleteConfirm) {
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) {
                    if let existing {
                        modelContext.delete(existing)
                        try? modelContext.save()
                    }
                    dismiss()
                }
            } message: {
                Text("This permanently deletes this \(activity.displayName.lowercased()) session.")
            }
            .onAppear {
                guard let existing else { return }
                activity = existing.activity
                let mins = existing.durationSeconds / 60
                let secs = existing.durationSeconds % 60
                minutesText = "\(mins)"
                secondsText = String(format: "%02d", secs)
                distanceText = existing.distanceMiles > 0 ? String(format: "%.2f", existing.distanceMiles) : ""
                caloriesText = existing.caloriesBurned > 0 ? "\(existing.caloriesBurned)" : ""
                heartRateText = existing.averageHeartRate > 0 ? "\(existing.averageHeartRate)" : ""
                notes = existing.notes
                performedAt = existing.performedAt
            }
        }
    }

    private func toggleStopwatch(now: Date) {
        if isStopwatchRunning {
            if let start = stopwatchStart {
                accumulatedSeconds += max(0, Int(now.timeIntervalSince(start)))
            }
            stopwatchStart = nil
            isStopwatchRunning = false
        } else {
            stopwatchStart = now
            isStopwatchRunning = true
        }
    }

    private func stopAndApplyStopwatch(now: Date) {
        let total = accumulatedSeconds + (stopwatchStart.map { max(0, Int(now.timeIntervalSince($0))) } ?? 0)
        stopwatchStart = nil
        isStopwatchRunning = false
        accumulatedSeconds = total
        minutesText = "\(total / 60)"
        secondsText = String(format: "%02d", total % 60)
    }

    private func resetStopwatch() {
        isStopwatchRunning = false
        stopwatchStart = nil
        accumulatedSeconds = 0
    }

    private func totalDurationIncludingStopwatch() -> Int {
        let live = accumulatedSeconds + (stopwatchStart.map { max(0, Int(Date.now.timeIntervalSince($0))) } ?? 0)
        if isStopwatchRunning || (parsedDurationSeconds == 0 && live > 0) {
            return max(parsedDurationSeconds, live)
        }
        return parsedDurationSeconds
    }

    private func saveCardio() {
        let finalDuration = totalDurationIncludingStopwatch()
        let finalDistance = activity.supportsDistance ? parsedDistance : 0

        if let existing {
            existing.activity = activity
            existing.durationSeconds = finalDuration
            existing.distanceMiles = finalDistance
            existing.caloriesBurned = parsedCalories
            existing.averageHeartRate = parsedHeartRate
            existing.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
            existing.performedAt = performedAt
        } else {
            let log = CardioLog(
                activity: activity,
                durationSeconds: finalDuration,
                distanceMiles: finalDistance,
                caloriesBurned: parsedCalories,
                averageHeartRate: parsedHeartRate,
                notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
                performedAt: performedAt
            )
            modelContext.insert(log)
        }
        try? modelContext.save()
    }
}
