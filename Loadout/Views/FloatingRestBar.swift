import SwiftUI

struct FloatingRestBar: View {
    @Environment(LiveActivityManager.self) private var timerManager

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            if let state = timerManager.activeState {
                let remaining = max(0, state.endTime.timeIntervalSince(context.date))
                let total = max(1, state.endTime.timeIntervalSince(state.startTime))
                let progress = min(1, max(0, remaining / total))
                let accent: Color = state.isFocusMode ? .indigo : .orange

                VStack(spacing: 8) {
                    SwiftUI.ProgressView(value: progress)
                        .tint(accent)

                    HStack(spacing: 12) {
                        Image(systemName: state.isFocusMode ? "brain.head.profile" : "dumbbell.fill")
                            .font(.headline)
                            .foregroundStyle(accent)

                        VStack(alignment: .leading, spacing: 1) {
                            Text(state.exerciseName)
                                .font(.subheadline.weight(.semibold))
                                .lineLimit(1)
                            Text(state.isFocusMode ? "Focus Round \(state.setNumber)" : "Next Set \(state.setNumber)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        Text(formatRemaining(remaining))
                            .font(.title3.weight(.bold).monospacedDigit())
                            .foregroundStyle(accent)
                    }

                    HStack(spacing: 8) {
                        Button("-15s") {
                            timerManager.adjustTimer(by: -15)
                        }
                        .font(.caption.weight(.semibold))
                        .buttonStyle(.bordered)
                        .frame(maxWidth: .infinity)

                        Button("+30s") {
                            timerManager.adjustTimer(by: 30)
                        }
                        .font(.caption.weight(.semibold))
                        .buttonStyle(.bordered)
                        .tint(accent)
                        .frame(maxWidth: .infinity)

                        Button("Skip") {
                            timerManager.skipTimer()
                        }
                        .font(.caption.weight(.semibold))
                        .buttonStyle(.borderedProminent)
                        .tint(accent)
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(12)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(accent.opacity(0.35), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.18), radius: 10, y: 4)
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
