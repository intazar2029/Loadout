import ActivityKit
import Foundation
import Observation

@MainActor
@Observable
final class LiveActivityManager {
    var activeState: RestTimerAttributes.ContentState?
    var lastErrorMessage: String?

    private var currentActivity: Activity<RestTimerAttributes>?
    private var notificationTask: Task<Void, Never>?

    var areLiveActivitiesEnabled: Bool {
        ActivityAuthorizationInfo().areActivitiesEnabled
    }

    init() {
        syncFromSystemActivities()
        notificationTask = Task { [weak self] in
            for await notification in NotificationCenter.default.notifications(named: .loadoutTimerUpdated) {
                guard let self else { break }
                self.handleTimerNotification(userInfo: notification.userInfo)
            }
        }
    }

    func startRestTimer(exerciseName: String, nextSetNumber: Int, durationSeconds: Int) {
        let clampedDuration = max(5, durationSeconds)
        startTimer(
            exerciseName: exerciseName,
            setNumber: max(1, nextSetNumber),
            durationSeconds: clampedDuration,
            isFocusMode: false
        )
    }

    func startFocusTimer(label: String, roundNumber: Int, durationSeconds: Int) {
        let clampedDuration = max(10, durationSeconds)
        startTimer(
            exerciseName: label,
            setNumber: max(1, roundNumber),
            durationSeconds: clampedDuration,
            isFocusMode: true
        )
    }

    func adjustTimer(by seconds: TimeInterval) {
        guard var state = activeState else { return }
        let newEnd = state.endTime.addingTimeInterval(seconds)
        if newEnd <= Date.now {
            skipTimer()
            return
        }
        state.endTime = newEnd
        if state.endTime <= state.startTime {
            state.startTime = Date.now
        }
        activeState = state
        updateSystemActivity(with: state)
    }

    func skipTimer() {
        activeState = nil
        let activityToEnd = currentActivity
        currentActivity = nil

        Task {
            if let activityToEnd {
                await activityToEnd.end(nil, dismissalPolicy: .immediate)
            }
            for activity in Activity<RestTimerAttributes>.activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
    }

    func clearIfExpired(now: Date = .now) {
        guard let state = activeState else { return }
        if state.endTime <= now {
            activeState = nil
            currentActivity = nil
        }
    }

    func syncFromSystemActivities() {
        if let existing = Activity<RestTimerAttributes>.activities.first {
            let state = existing.content.state
            if state.endTime > Date.now {
                currentActivity = existing
                activeState = state
            } else {
                currentActivity = nil
                activeState = nil
                Task {
                    await existing.end(nil, dismissalPolicy: .immediate)
                }
            }
        } else if let active = activeState, active.endTime <= Date.now {
            activeState = nil
            currentActivity = nil
        }
    }

    private func startTimer(
        exerciseName: String,
        setNumber: Int,
        durationSeconds: Int,
        isFocusMode: Bool
    ) {
        let now = Date.now
        let state = RestTimerAttributes.ContentState(
            endTime: now.addingTimeInterval(TimeInterval(durationSeconds)),
            startTime: now,
            exerciseName: exerciseName,
            setNumber: setNumber,
            isFocusMode: isFocusMode
        )

        activeState = state
        lastErrorMessage = nil

        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            // Gracefully degrade to in-app floating rest bar.
            return
        }

        if let existing = currentActivity ?? Activity<RestTimerAttributes>.activities.first {
            currentActivity = existing
            let content = ActivityContent(state: state, staleDate: state.endTime.addingTimeInterval(60))
            Task {
                await existing.update(content)
            }
            return
        }

        let attributes = RestTimerAttributes()
        let content = ActivityContent(state: state, staleDate: state.endTime.addingTimeInterval(60))
        do {
            let activity = try Activity<RestTimerAttributes>.request(
                attributes: attributes,
                content: content,
                pushType: nil
            )
            currentActivity = activity
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    private func updateSystemActivity(with state: RestTimerAttributes.ContentState) {
        guard let activity = currentActivity ?? Activity<RestTimerAttributes>.activities.first else {
            return
        }
        currentActivity = activity
        let content = ActivityContent(state: state, staleDate: state.endTime.addingTimeInterval(60))
        Task {
            await activity.update(content)
        }
    }

    private func handleTimerNotification(userInfo: [AnyHashable: Any]?) {
        guard let actionRaw = userInfo?[LoadoutTimerNotificationKey.action] as? String,
              let action = LoadoutTimerAction(rawValue: actionRaw) else {
            syncFromSystemActivities()
            return
        }

        switch action {
        case .skip:
            activeState = nil
            currentActivity = nil
        case .adjust:
            if let endTime = userInfo?[LoadoutTimerNotificationKey.endTime] as? Date {
                if endTime <= Date.now {
                    activeState = nil
                    currentActivity = nil
                } else if var state = activeState {
                    state.endTime = endTime
                    activeState = state
                } else {
                    syncFromSystemActivities()
                }
            } else {
                syncFromSystemActivities()
            }
        }
    }
}
