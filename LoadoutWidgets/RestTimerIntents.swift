import ActivityKit
import AppIntents
import Foundation

struct AddRestTimeIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Add 30 Seconds"
    static var description = IntentDescription("Adds 30 seconds to the active Loadout timer.")
    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult {
        await RestTimerIntentHandler.adjust(by: 30)
        return .result()
    }
}

struct SubtractRestTimeIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Subtract 15 Seconds"
    static var description = IntentDescription("Subtracts 15 seconds from the active Loadout timer.")
    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult {
        await RestTimerIntentHandler.adjust(by: -15)
        return .result()
    }
}

struct SkipRestTimerIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Skip Timer"
    static var description = IntentDescription("Ends the active Loadout rest or focus timer.")
    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult {
        await RestTimerIntentHandler.skip()
        return .result()
    }
}

enum RestTimerIntentHandler {
    static func adjust(by seconds: TimeInterval) async {
        let now = Date.now
        var latestEndTime: Date?
        var endedAll = false

        for activity in Activity<RestTimerAttributes>.activities {
            var updated = activity.content.state
            let newEnd = updated.endTime.addingTimeInterval(seconds)
            if newEnd <= now {
                await activity.end(nil, dismissalPolicy: .immediate)
                endedAll = true
            } else {
                updated.endTime = newEnd
                if updated.endTime <= updated.startTime {
                    updated.startTime = now
                }
                latestEndTime = updated.endTime
                let content = ActivityContent(state: updated, staleDate: updated.endTime.addingTimeInterval(60))
                await activity.update(content)
            }
        }

        await MainActor.run {
            if let latestEndTime {
                NotificationCenter.default.post(
                    name: .loadoutTimerUpdated,
                    object: nil,
                    userInfo: [
                        LoadoutTimerNotificationKey.action: LoadoutTimerAction.adjust.rawValue,
                        LoadoutTimerNotificationKey.endTime: latestEndTime
                    ]
                )
            } else if endedAll {
                NotificationCenter.default.post(
                    name: .loadoutTimerUpdated,
                    object: nil,
                    userInfo: [
                        LoadoutTimerNotificationKey.action: LoadoutTimerAction.skip.rawValue
                    ]
                )
            }
        }
    }

    static func skip() async {
        for activity in Activity<RestTimerAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }

        await MainActor.run {
            NotificationCenter.default.post(
                name: .loadoutTimerUpdated,
                object: nil,
                userInfo: [
                    LoadoutTimerNotificationKey.action: LoadoutTimerAction.skip.rawValue
                ]
            )
        }
    }
}
