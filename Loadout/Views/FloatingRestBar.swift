import SwiftUI

struct FloatingRestBar: View {
    @Environment(LiveActivityManager.self) private var timerManager

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            if let state = timerManager.activeState {
                let remaining = max(0, state.endTime.timeIntervalSince(context.date))
                let total = max(1, state.endTime.timeIntervalSince(state.startTime))
                let progress = min(1, max(0, remaining / total))
                let accent: Color = state.isFocusMode ? LoadoutTheme.cyberCyan : LoadoutTheme.crimson

                VStack(spacing: 8) {
                    SwiftUI.ProgressView(value: progress)
                        .tint(accent)

                    HStack(spacing: 12) {
                        Image(systemName: state.isFocusMode ? "brain.head.profile" : "dumbbell.fill")
                            .font(.headline)
                            .foregroundStyle(accent)
                            .shadow(color: accent.opacity(0.6), radius: 6)

                        VStack(alignment: .leading, spacing: 1) {
                            Text(state.exerciseName)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            Text(state.isFocusMode ? "FOCUS ROUND \(state.setNumber)" : "NEXT SET · \(state.setNumber)")
                                .font(.system(size: 10, weight: .bold))
                                .tracking(1.0)
                                .foregroundStyle(.white.opacity(0.6))
                        }

                        Spacer()

                        Text(formatRemaining(remaining))
                            .font(.title3.weight(.heavy).monospacedDigit())
                            .foregroundStyle(accent)
                            .shadow(color: accent.opacity(0.5), radius: 6)
                    }

                    HStack(spacing: 8) {
                        Button("-15s") {
                            timerManager.adjustTimer(by: -15)
                        }
                        .font(.caption.weight(.bold))
                        .buttonStyle(.bordered)
                        .tint(.white.opacity(0.85))
                        .frame(maxWidth: .infinity)

                        Button("+30s") {
                            timerManager.adjustTimer(by: 30)
                        }
                        .font(.caption.weight(.bold))
                        .buttonStyle(.bordered)
                        .tint(accent)
                        .frame(maxWidth: .infinity)

                        Button("Skip") {
                            timerManager.skipTimer()
                        }
                        .font(.caption.weight(.bold))
                        .buttonStyle(.borderedProminent)
                        .tint(accent)
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(12)
                .background(
                    LoadoutTheme.surface.opacity(0.92),
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(accent.opacity(0.6), lineWidth: 1.2)
                )
                .shadow(color: accent.opacity(0.28), radius: 14, y: 4)
                .padding(.horizontal, 12)
                .padding(.bottom, 58)
                .onChange(of: remaining <= 0) { _, expired in
                    if expired {
                        timerManager.clearIfExpired(now: context.date)
                    }
                }
            }
        }
    }

    private func formatRemaining(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded(.up)))
        let minutes = total / 60
        let secs = total % 60
        return String(format: "%d:%02d", minutes, secs)
    }
}
