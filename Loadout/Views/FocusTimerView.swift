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
                VStack(spacing: 22) {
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
                        .foregroundStyle(.white.opacity(0.65))
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .hudCard(cornerRadius: 14)
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        HUDSectionHeader(title: "Session Config")
                        TextField("Deep Work, Study, Reading...", text: $sessionLabel)
                            .textFieldStyle(.roundedBorder)

                        Text("PRESETS")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(1.1)
                            .foregroundStyle(.white.opacity(0.55))
                        HStack(spacing: 10) {
                            ForEach(presets, id: \.label) { preset in
                                let active = focusMinutes == preset.focus && breakMinutes == preset.rest
                                Button {
                                    focusMinutes = preset.focus
                                    breakMinutes = preset.rest
                                } label: {
                                    Text(preset.label)
                                        .font(.subheadline.weight(.bold).monospacedDigit())
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(
                                            active ? LoadoutTheme.crimson.opacity(0.24) : Color.white.opacity(0.06),
                                            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .stroke(active ? LoadoutTheme.crimson : Color.white.opacity(0.08), lineWidth: 1)
                                        )
                                        .foregroundStyle(active ? LoadoutTheme.pulseRed : .white)
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        Stepper("Focus: \(focusMinutes) min", value: $focusMinutes, in: 5...120, step: 5)
                        Stepper("Break: \(breakMinutes) min", value: $breakMinutes, in: 1...30, step: 1)
                        Stepper("Round: \(roundNumber)", value: $roundNumber, in: 1...20)
                    }
                    .padding(16)
                    .hudCard(cornerRadius: 18)
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 130)
            }
            .background(TacticalBackground())
            .navigationTitle("FOCUS")
        }
    }

    private var timerRingCard: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let configuredSeconds = TimeInterval((isBreakPhase ? breakMinutes : focusMinutes) * 60)
            let state = activeFocusState
            let remaining = state.map { max(0, $0.endTime.timeIntervalSince(context.date)) } ?? configuredSeconds
            let total = state.map { max(1, $0.endTime.timeIntervalSince($0.startTime)) } ?? max(1, configuredSeconds)
            let progress = min(1, max(0, remaining / total))
            let accent: Color = isBreakPhase ? LoadoutTheme.cyberCyan : LoadoutTheme.crimson

            VStack(spacing: 22) {
                ZStack {
                    Circle()
                        .stroke(accent.opacity(0.16), style: StrokeStyle(lineWidth: 2, dash: [4, 8]))
                        .frame(width: 242, height: 242)

                    Circle()
                        .stroke(accent.opacity(0.18), lineWidth: 14)

                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(accent, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .shadow(color: accent.opacity(0.65), radius: 10)
                        .animation(.linear(duration: 0.5), value: progress)

                    VStack(spacing: 4) {
                        Text(formatTime(remaining))
                            .font(.system(size: 46, weight: .heavy, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                        Text((state?.exerciseName ?? (isBreakPhase ? "Recovery Break" : sessionLabel)).uppercased())
                            .font(.system(size: 11, weight: .bold))
                            .tracking(1.2)
                            .foregroundStyle(accent)
                        Text("ROUND \(state?.setNumber ?? roundNumber)")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(1.0)
                            .foregroundStyle(.white.opacity(0.5))
                    }
                }
                .frame(width: 216, height: 216)
                .padding(.vertical, 12)

                if state != nil {
                    HStack(spacing: 10) {
                        Button("-1m") {
                            timerManager.adjustTimer(by: -60)
                        }
                        .buttonStyle(.bordered)
                        .tint(.white.opacity(0.85))
                        .frame(maxWidth: .infinity)

                        Button("+5m") {
                            timerManager.adjustTimer(by: 300)
                        }
                        .buttonStyle(.bordered)
                        .tint(accent)
                        .frame(maxWidth: .infinity)

                        Button("END") {
                            timerManager.skipTimer()
                            if !isBreakPhase {
                                roundNumber += 1
                            }
                            isBreakPhase.toggle()
                        }
                        .fontWeight(.heavy)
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
                            isBreakPhase ? "START BREAK (\(breakMinutes)M)" : "START FOCUS (\(focusMinutes)M)",
                            systemImage: "play.fill"
                        )
                        .font(.subheadline.weight(.heavy))
                        .tracking(1.0)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(accent)
                }
            }
            .padding(20)
            .hudCard(cornerRadius: 22, accent: accent, glowing: state != nil)
        }
    }

    private func formatTime(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded(.up)))
        let minutes = total / 60
        let secs = total % 60
        return String(format: "%02d:%02d", minutes, secs)
    }
}
