import ActivityKit
import Foundation

public struct RestTimerAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        public var endTime: Date
        public var startTime: Date
        public var exerciseName: String
        public var setNumber: Int
        public var isFocusMode: Bool

        public init(
            endTime: Date,
            startTime: Date = .now,
            exerciseName: String,
            setNumber: Int,
            isFocusMode: Bool = false
        ) {
            self.endTime = endTime
            self.startTime = startTime
            self.exerciseName = exerciseName
            self.setNumber = setNumber
            self.isFocusMode = isFocusMode
        }

        public var isActive: Bool {
            endTime > Date.now
        }

        public var clampedEndTime: Date {
            max(Date.now, endTime)
        }
    }

    public var sessionId: String

    public init(sessionId: String = UUID().uuidString) {
        self.sessionId = sessionId
    }
}

public enum LoadoutTimerAction: String {
    case adjust
    case skip
}

public enum LoadoutTimerNotificationKey {
    public static let action = "action"
    public static let endTime = "endTime"
    public static let startTime = "startTime"
    public static let exerciseName = "exerciseName"
    public static let setNumber = "setNumber"
    public static let isFocusMode = "isFocusMode"
}

public extension Notification.Name {
    static let loadoutTimerUpdated = Notification.Name("com.ayaan.loadout.timerUpdated")
}
