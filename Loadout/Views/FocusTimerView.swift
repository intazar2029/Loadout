import SwiftUI

struct FocusTimerView: View {
    @Environment(LiveActivityManager.self) private var timerManager

    @AppStorage("focusMinutes") private var focusMinutes: Int = 25
    @AppStorage("breakMinutes") private var breakMinutes: Int = 5

    @State private var sessionLabel: String = "Deep Work"
    @State private var roundNumber: Int = 1
    @State private var isBreakPhase: Bool = false

    private let presets: [(label: String, focus: Int, rest: Int)] = [
        ("25 / 5", 25, 5),
        ("50 / 10", 50, 10),
        ("15 / 3", 15, 3)
    ]

    private var activeFocusState: RestTimerAttributes.ContentState? {
        guard let state = timerManager.activeState, state.isFocusMode else { return nil }
        return state
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    Picker("Phase", selection: $isBreakPhase) {
                        Text("Focus").tag(false)
                        Text("Break").tag(true)
                    }
                    .pickerStyle(.segmented)

                    timerRingCard

                    if !timerManager.areLiveActivitiesEnabled {
                        Label(
                            "Live Activities are disabled. Focus countdown runs inside the app bar.",
                            systemImage: "info.circle"
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Session Label")
                            .font(.subheadline.weight(.semibold))
                        TextField("Deep Work, Study, Reading...", text: $sessionLabel)
                            .textFieldStyle(.roundedBorder)

                        Text("Presets")
                            .font(.subheadline.weight(.semibold))
                            .padding(.top, 4)
                        HStack(spacing: 10) {
                            ForEach(presets, id: \.label) { preset in
                                Button {
                                    focusMinutes = preset.focus
                                    breakMinutes = preset.rest
                                } label: {
                                    Text(preset.label)
                                        .font(.subheadline.weight(.semibold))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(
                                            focusMinutes == preset.focus && breakMinutes == preset.rest
                                            ? Color.indigo.opacity(0.22)
                                            : Color(.secondarySystemFill),
                                            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        )
                                        .foregroundStyle(
                                            focusMinutes == preset.focus && breakMinutes == preset.rest
                                            ? .indigo : .primary
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        Stepper("Focus: \(focusMinutes) min", value: $focusMinutes, in: 5...120, step: 5)
                        Stepper("Break: \(breakMinutes) min", value: $breakMinutes, in: 1...30, step: 1)
                        Stepper("Round: \(roundNumber)", value: $roundNumber, in: 1...20)
                    }
                    .padding(16)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 130)
            }
            .navigationTitle("Focus")
        }
    }

    private var timerRingCard: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let configuredSeconds = TimeInterval((isBreakPhase ? breakMinutes : focusMinutes) * 60)
            let state = activeFocusState
            let remaining = state.map { max(0, $0.endTime.timeIntervalSince(context.date)) } ?? configuredSeconds
            let total = state.map { max(1, $0.endTime.timeIntervalSince($0.startTime)) } ?? max(1, configuredSeconds)
            let progress = min(1, max(0, remaining / total))
            let accent: Color = isBreakPhase ? .teal : .indigo

            VStack(spacing: 20) {
                ZStack {
                    Circle()
                        .stroke(accent.opacity(0.18), lineWidth: 16)

                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(accent, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.linear(duration: 0.5), value: progress)

                    VStack(spacing: 4) {
                        Text(formatTime(remaining))
                            .font(.system(size: 46, weight: .bold, design: .rounded))
                            .monospacedDigit()
                        Text(state?.exerciseName ?? (isBreakPhase ? "Recovery Break" : sessionLabel))
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                        Text("Round \(state?.setNumber ?? roundNumber)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(width: 220, height: 220)

                if state != nil {
                    HStack(spacing: 10) {
                        Button("-1m") {
                            timerManager.adjustTimer(by: -60)
                        }
                        .buttonStyle(.bordered)
                        .frame(maxWidth: .infinity)

                        Button("+5m") {
                            timerManager.adjustTimer(by: 300)
                        }
                        .buttonStyle(.bordered)
                        .tint(accent)
                        .frame(maxWidth: .infinity)

                        Button("End") {
                            timerManager.skipTimer()
                            if !isBreakPhase {
                                roundNumber += 1
                            }
                            isBreakPhase.toggle()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(accent)
                        .frame(maxWidth: .infinity)
                    }
                } else {
                    Button {
                        let label = isBreakPhase ? "Break" : (sessionLabel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Focus" : sessionLabel)
                        timerManager.startFocusTimer(
                            label: label,
                            roundNumber: roundNumber,
                            durationSeconds: Int(configuredSeconds)
                        )
                    } label: {
                        Label(
                            isBreakPhase ? "Start Break (\(breakMinutes)m)" : "Start Focus (\(focusMinutes)m)",
                            systemImage: "play.fill"
                        )
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(accent)
                }
            }
            .padding(20)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
    }

    private func formatTime(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded(.up)))
        let minutes = total / 60
        let secs = total % 60
        return String(format: "%02d:%02d", minutes, secs)
    }
}
