import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

private enum LiveTheme {
    static let crimson = Color(red: 1.0, green: 0.118, blue: 0.235)
    static let cyberCyan = Color(red: 0.17, green: 0.90, blue: 1.0)
    static let restBg = Color(red: 0.08, green: 0.02, blue: 0.035)
    static let focusBg = Color(red: 0.02, green: 0.055, blue: 0.08)
}

struct RestTimerLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: RestTimerAttributes.self) { context in
            LockScreenTimerView(state: context.state)
                .activityBackgroundTint(backgroundTint(for: context.state))
                .activitySystemActionForegroundColor(.white)
                .widgetURL(deepLinkURL(for: context.state))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 6) {
                        Image(systemName: iconName(for: context.state))
                            .font(.headline)
                            .foregroundStyle(accentColor(for: context.state))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(context.state.exerciseName)
                                .font(.subheadline.weight(.semibold))
                                .lineLimit(1)
                            Text(subtitle(for: context.state))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.leading, 4)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    countdownText(for: context.state)
                        .font(.title2.weight(.bold))
                        .foregroundStyle(accentColor(for: context.state))
                        .padding(.trailing, 4)
                }

                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 8) {
                        progressBar(for: context.state)
                        controlsRow(for: context.state)
                    }
                    .padding(.top, 4)
                }
            } compactLeading: {
                Image(systemName: iconName(for: context.state))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(accentColor(for: context.state))
            } compactTrailing: {
                countdownText(for: context.state)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(accentColor(for: context.state))
                    .frame(maxWidth: 52, alignment: .trailing)
            } minimal: {
                Image(systemName: iconName(for: context.state))
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(accentColor(for: context.state))
            }
            .keylineTint(accentColor(for: context.state))
            .widgetURL(deepLinkURL(for: context.state))
        }
    }

    private func accentColor(for state: RestTimerAttributes.ContentState) -> Color {
        state.isFocusMode ? LiveTheme.cyberCyan : LiveTheme.crimson
    }

    private func backgroundTint(for state: RestTimerAttributes.ContentState) -> Color {
        state.isFocusMode ? LiveTheme.focusBg : LiveTheme.restBg
    }

    private func iconName(for state: RestTimerAttributes.ContentState) -> String {
        state.isFocusMode ? "brain.head.profile" : "dumbbell.fill"
    }

    private func subtitle(for state: RestTimerAttributes.ContentState) -> String {
        state.isFocusMode ? "ROUND \(state.setNumber)" : "NEXT SET \(state.setNumber)"
    }

    private func deepLinkURL(for state: RestTimerAttributes.ContentState) -> URL {
        state.isFocusMode ? DeepLink.focus.url : DeepLink.startWorkout.url
    }

    @ViewBuilder
    private func countdownText(for state: RestTimerAttributes.ContentState) -> some View {
        if state.endTime > Date.now {
            Text(timerInterval: Date.now...state.endTime, countsDown: true)
                .monospacedDigit()
                .contentTransition(.numericText(countsDown: true))
        } else {
            Text("0:00")
                .monospacedDigit()
        }
    }

    @ViewBuilder
    private func progressBar(for state: RestTimerAttributes.ContentState) -> some View {
        if state.endTime > state.startTime {
            ProgressView(timerInterval: state.startTime...state.endTime, countsDown: true)
                .labelsHidden()
                .tint(accentColor(for: state))
        }
    }

    @ViewBuilder
    private func controlsRow(for state: RestTimerAttributes.ContentState) -> some View {
        HStack(spacing: 8) {
            Button(intent: SubtractRestTimeIntent()) {
                Label("-15s", systemImage: "gobackward.15")
                    .font(.caption.weight(.semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .tint(.white.opacity(0.85))

            Button(intent: AddRestTimeIntent()) {
                Label("+30s", systemImage: "goforward.30")
                    .font(.caption.weight(.semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .tint(accentColor(for: state))

            Button(intent: SkipRestTimerIntent()) {
                Label("Skip", systemImage: "forward.end.fill")
                    .font(.caption.weight(.semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(accentColor(for: state))
        }
    }
}

private struct LockScreenTimerView: View {
    let state: RestTimerAttributes.ContentState

    private var accentColor: Color {
        state.isFocusMode ? LiveTheme.cyberCyan : LiveTheme.crimson
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center) {
                HStack(spacing: 8) {
                    Image(systemName: state.isFocusMode ? "brain.head.profile" : "dumbbell.fill")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(accentColor)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(state.exerciseName)
                            .font(.headline)
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(state.isFocusMode ? "FOCUS ROUND \(state.setNumber)" : "UP NEXT · SET \(state.setNumber)")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(1.0)
                            .foregroundStyle(.white.opacity(0.70))
                    }
                }

                Spacer()

                if state.endTime > Date.now {
                    Text(timerInterval: Date.now...state.endTime, countsDown: true)
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(accentColor)
                        .contentTransition(.numericText(countsDown: true))
                        .multilineTextAlignment(.trailing)
                } else {
                    Text("DONE")
                        .font(.title3.weight(.heavy))
                        .foregroundStyle(accentColor)
                }
            }

            if state.endTime > state.startTime {
                ProgressView(timerInterval: state.startTime...state.endTime, countsDown: true)
                    .labelsHidden()
                    .tint(accentColor)
            }

            HStack(spacing: 8) {
                Button(intent: SubtractRestTimeIntent()) {
                    Text("-15s")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(.white.opacity(0.85))

                Button(intent: AddRestTimeIntent()) {
                    Text("+30s")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(accentColor)

                Button(intent: SkipRestTimerIntent()) {
                    Text("Skip")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(accentColor)
            }
        }
        .padding(14)
    }
}
