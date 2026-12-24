import Foundation

public enum DeepLink: String, CaseIterable, Identifiable {
    case startWorkout = "start-workout"
    case logMeal = "log-meal"
    case habits = "habits"
    case focus = "focus"

    public static let scheme = "loadout"

    public var id: String { rawValue }

    public var url: URL {
        URL(string: "\(Self.scheme)://\(rawValue)")!
    }

    public var label: String {
        switch self {
        case .startWorkout: return "Workout"
        case .logMeal: return "Log Meal"
        case .habits: return "Habits"
        case .focus: return "Focus"
        }
    }

    public var systemImage: String {
        switch self {
        case .startWorkout: return "dumbbell.fill"
        case .logMeal: return "fork.knife"
        case .habits: return "checklist"
        case .focus: return "timer"
        }
    }

    public init?(url: URL) {
        guard url.scheme?.lowercased() == Self.scheme else { return nil }
        let host = url.host?.lowercased() ?? ""
        let pathTrimmed = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/")).lowercased()
        let key = host.isEmpty ? pathTrimmed : host
        self.init(rawValue: key)
    }
}
