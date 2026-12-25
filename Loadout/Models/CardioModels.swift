import Foundation
import SwiftData

public enum CardioActivity: String, Codable, CaseIterable, Identifiable {
    case running
    case walking
    case cycling
    case rowing
    case stairmaster
    case elliptical
    case swimming
    case hiit
    case jumpRope
    case other

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .running: return "Run"
        case .walking: return "Walk"
        case .cycling: return "Cycle"
        case .rowing: return "Row"
        case .stairmaster: return "Stairs"
        case .elliptical: return "Elliptical"
        case .swimming: return "Swim"
        case .hiit: return "HIIT"
        case .jumpRope: return "Jump Rope"
        case .other: return "Other"
        }
    }

    public var systemImage: String {
        switch self {
        case .running: return "figure.run"
        case .walking: return "figure.walk"
        case .cycling: return "bicycle"
        case .rowing: return "figure.rower"
        case .stairmaster: return "figure.stair.stepper"
        case .elliptical: return "figure.elliptical"
        case .swimming: return "figure.pool.swim"
        case .hiit: return "bolt.heart.fill"
        case .jumpRope: return "figure.jumprope"
        case .other: return "heart.circle.fill"
        }
    }

    public var usesSpeedInsteadOfPace: Bool {
        self == .cycling
    }

    public var supportsDistance: Bool {
        switch self {
        case .hiit, .jumpRope, .stairmaster: return false
        default: return true
        }
    }
}

@Model
public final class CardioLog {
    public var id: UUID = UUID()
    public var activityRawValue: String = CardioActivity.running.rawValue
    public var durationSeconds: Int = 1800
    public var distanceMiles: Double = 0
    public var caloriesBurned: Int = 0
    public var averageHeartRate: Int = 0
    public var notes: String = ""
    public var performedAt: Date = Date.now

    public init(
        id: UUID = UUID(),
        activity: CardioActivity = .running,
        durationSeconds: Int = 1800,
        distanceMiles: Double = 0,
        caloriesBurned: Int = 0,
        averageHeartRate: Int = 0,
        notes: String = "",
        performedAt: Date = .now
    ) {
        self.id = id
        self.activityRawValue = activity.rawValue
        self.durationSeconds = max(0, durationSeconds)
        self.distanceMiles = max(0, distanceMiles)
        self.caloriesBurned = max(0, caloriesBurned)
        self.averageHeartRate = max(0, averageHeartRate)
        self.notes = notes
        self.performedAt = performedAt
    }

    public var activity: CardioActivity {
        get { CardioActivity(rawValue: activityRawValue) ?? .other }
        set { activityRawValue = newValue.rawValue }
    }

    public var durationMinutes: Double {
        Double(durationSeconds) / 60.0
    }

    public var formattedDuration: String {
        Self.formatDuration(durationSeconds)
    }

    public var formattedDistance: String? {
        guard distanceMiles > 0 else { return nil }
        return String(format: distanceMiles.truncatingRemainder(dividingBy: 1) == 0 ? "%.0f mi" : "%.2f mi", distanceMiles)
    }

    public var paceOrSpeedLabel: String? {
        Self.formatPaceOrSpeed(
            activity: activity,
            durationSeconds: durationSeconds,
            distanceMiles: distanceMiles
        )
    }

    public static func formatDuration(_ totalSeconds: Int) -> String {
        let clamped = max(0, totalSeconds)
        let hours = clamped / 3600
        let minutes = (clamped % 3600) / 60
        let seconds = clamped % 60
        if hours > 0 {
            return String(format: "%dh %02dm", hours, minutes)
        }
        return String(format: "%d:%02d", minutes, seconds)
    }

    public static func formatPaceOrSpeed(
        activity: CardioActivity,
        durationSeconds: Int,
        distanceMiles: Double
    ) -> String? {
        guard durationSeconds > 0, distanceMiles > 0.01 else { return nil }
        if activity.usesSpeedInsteadOfPace {
            let mph = distanceMiles / (Double(durationSeconds) / 3600.0)
            return String(format: "%.1f mph", mph)
        } else {
            let secPerMile = Int((Double(durationSeconds) / distanceMiles).rounded())
            let mins = secPerMile / 60
            let secs = secPerMile % 60
            return String(format: "%d:%02d /mi", mins, secs)
        }
    }
}
