import Foundation
import SwiftData

public enum SetTag: String, Codable, CaseIterable, Identifiable {
    case working
    case warmup
    case drop
    case failure

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .working: return "Working"
        case .warmup: return "Warmup"
        case .drop: return "Drop"
        case .failure: return "Failure"
        }
    }

    public var shortLabel: String {
        switch self {
        case .working: return "W"
        case .warmup: return "WU"
        case .drop: return "D"
        case .failure: return "F"
        }
    }

    public var countsTowardVolume: Bool {
        self != .warmup
    }
}

@Model
public final class WorkoutTemplate {
    public var id: UUID = UUID()
    public var name: String = ""
    public var notes: String = ""
    public var createdAt: Date = Date.now

    @Relationship(deleteRule: .cascade, inverse: \TemplateExercise.template)
    public var exercises: [TemplateExercise] = []

    public init(
        id: UUID = UUID(),
        name: String,
        notes: String = "",
        createdAt: Date = .now,
        exercises: [TemplateExercise] = []
    ) {
        self.id = id
        self.name = name
        self.notes = notes
        self.createdAt = createdAt
        self.exercises = exercises
    }

    public var sortedExercises: [TemplateExercise] {
        exercises.sorted { $0.orderIndex < $1.orderIndex }
    }
}

@Model
public final class TemplateExercise {
    public var id: UUID = UUID()
    public var name: String = ""
    public var muscleGroup: String = "Other"
    public var orderIndex: Int = 0
    public var defaultSets: Int = 3
    public var defaultReps: Int = 10
    public var defaultRestSeconds: Int = 90
    public var supersetGroupId: UUID?
    public var template: WorkoutTemplate?

    public init(
        id: UUID = UUID(),
        name: String,
        muscleGroup: String = "Other",
        orderIndex: Int = 0,
        defaultSets: Int = 3,
        defaultReps: Int = 10,
        defaultRestSeconds: Int = 90,
        supersetGroupId: UUID? = nil,
        template: WorkoutTemplate? = nil
    ) {
        self.id = id
        self.name = name
        self.muscleGroup = muscleGroup
        self.orderIndex = orderIndex
        self.defaultSets = defaultSets
        self.defaultReps = defaultReps
        self.defaultRestSeconds = defaultRestSeconds
        self.supersetGroupId = supersetGroupId
        self.template = template
    }
}

@Model
public final class WorkoutSession {
    public var id: UUID = UUID()
    public var name: String = ""
    public var startedAt: Date = Date.now
    public var completedAt: Date?
    public var notes: String = ""
    public var isCompleted: Bool = false

    @Relationship(deleteRule: .cascade, inverse: \ExerciseLog.session)
    public var exercises: [ExerciseLog] = []

    public init(
        id: UUID = UUID(),
        name: String,
        startedAt: Date = .now,
        completedAt: Date? = nil,
        notes: String = "",
        isCompleted: Bool = false,
        exercises: [ExerciseLog] = []
    ) {
        self.id = id
        self.name = name
        self.startedAt = startedAt
        self.completedAt = completedAt
        self.notes = notes
        self.isCompleted = isCompleted
        self.exercises = exercises
    }

    public var sortedExercises: [ExerciseLog] {
        exercises.sorted { $0.orderIndex < $1.orderIndex }
    }

    public var totalWorkingVolume: Double {
        exercises.reduce(0) { $0 + $1.workingVolume }
    }

    public var completedWorkingSetsCount: Int {
        exercises.reduce(0) { $0 + $1.completedWorkingSetsCount }
    }

    public var durationSeconds: TimeInterval {
        let end = completedAt ?? Date.now
        return max(0, end.timeIntervalSince(startedAt))
    }
}

@Model
public final class ExerciseLog {
    public var id: UUID = UUID()
    public var name: String = ""
    public var orderIndex: Int = 0
    public var restSeconds: Int = 90
    public var supersetGroupId: UUID?
    public var session: WorkoutSession?

    @Relationship(deleteRule: .cascade, inverse: \SetLog.exercise)
    public var sets: [SetLog] = []

    public init(
        id: UUID = UUID(),
        name: String,
        orderIndex: Int = 0,
        restSeconds: Int = 90,
        supersetGroupId: UUID? = nil,
        session: WorkoutSession? = nil,
        sets: [SetLog] = []
    ) {
        self.id = id
        self.name = name
        self.orderIndex = orderIndex
        self.restSeconds = restSeconds
        self.supersetGroupId = supersetGroupId
        self.session = session
        self.sets = sets
    }

    public var sortedSets: [SetLog] {
        sets.sorted { $0.orderIndex < $1.orderIndex }
    }

    public var workingVolume: Double {
        sets.filter { $0.isCompleted && $0.tag.countsTowardVolume }
            .reduce(0) { $0 + ($1.weight * Double($1.reps)) }
    }

    public var completedWorkingSetsCount: Int {
        sets.filter { $0.isCompleted && $0.tag.countsTowardVolume }.count
    }

    public var bestEstimated1RM: Double {
        sets.filter { $0.isCompleted && $0.tag.countsTowardVolume && $0.weight > 0 && $0.reps > 0 }
            .map { $0.estimated1RM }
            .max() ?? 0
    }
}

@Model
public final class SetLog {
    public var id: UUID = UUID()
    public var orderIndex: Int = 0
    public var weight: Double = 0
    public var reps: Int = 0
    public var isCompleted: Bool = false
    public var completedAt: Date?
    public var tagRawValue: String = SetTag.working.rawValue
    public var exercise: ExerciseLog?

    public init(
        id: UUID = UUID(),
        orderIndex: Int = 0,
        weight: Double = 0,
        reps: Int = 0,
        isCompleted: Bool = false,
        completedAt: Date? = nil,
        tag: SetTag = .working,
        exercise: ExerciseLog? = nil
    ) {
        self.id = id
        self.orderIndex = orderIndex
        self.weight = weight
        self.reps = reps
        self.isCompleted = isCompleted
        self.completedAt = completedAt
        self.tagRawValue = tag.rawValue
        self.exercise = exercise
    }

    public var tag: SetTag {
        get { SetTag(rawValue: tagRawValue) ?? .working }
        set { tagRawValue = newValue.rawValue }
    }

    public var estimated1RM: Double {
        guard weight > 0, reps > 0 else { return 0 }
        if reps == 1 { return weight }
        return weight * (1.0 + Double(reps) / 30.0)
    }
}
