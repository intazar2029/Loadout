import CoreTransferable
import Foundation
import UniformTypeIdentifiers

struct LoadoutExportPayload: Codable {
    let exportedAt: Date
    let appVersion: String
    let templates: [WorkoutTemplateDTO]
    let sessions: [WorkoutSessionDTO]
    let macroEntries: [MacroLogEntryDTO]
    let savedMeals: [SavedMealDTO]
    let dailyTargets: [DailyTargetsDTO]
    let habits: [HabitItemDTO]
    let cardioLogs: [CardioLogDTO]?

    struct WorkoutTemplateDTO: Codable {
        let id: UUID
        let name: String
        let notes: String
        let createdAt: Date
        let exercises: [TemplateExerciseDTO]
    }

    struct TemplateExerciseDTO: Codable {
        let id: UUID
        let name: String
        let muscleGroup: String
        let orderIndex: Int
        let defaultSets: Int
        let defaultReps: Int
        let defaultRestSeconds: Int
        let supersetGroupId: UUID?
    }

    struct WorkoutSessionDTO: Codable {
        let id: UUID
        let name: String
        let startedAt: Date
        let completedAt: Date?
        let notes: String
        let isCompleted: Bool
        let exercises: [ExerciseLogDTO]
    }

    struct ExerciseLogDTO: Codable {
        let id: UUID
        let name: String
        let orderIndex: Int
        let restSeconds: Int
        let supersetGroupId: UUID?
        let sets: [SetLogDTO]
    }

    struct SetLogDTO: Codable {
        let id: UUID
        let orderIndex: Int
        let weight: Double
        let reps: Int
        let isCompleted: Bool
        let completedAt: Date?
        let tag: String
    }

    struct MacroLogEntryDTO: Codable {
        let id: UUID
        let name: String
        let calories: Int
        let protein: Double
        let carbs: Double
        let fats: Double
        let loggedAt: Date
    }

    struct SavedMealDTO: Codable {
        let id: UUID
        let name: String
        let calories: Int
        let protein: Double
        let carbs: Double
        let fats: Double
        let isFavorite: Bool
        let createdAt: Date
    }

    struct DailyTargetsDTO: Codable {
        let id: UUID
        let calories: Int
        let protein: Double
        let carbs: Double
        let fats: Double
        let updatedAt: Date
    }

    struct HabitItemDTO: Codable {
        let id: UUID
        let title: String
        let iconName: String
        let colorName: String
        let orderIndex: Int
        let completionDates: [Date]
        let createdAt: Date
    }

    struct CardioLogDTO: Codable {
        let id: UUID
        let activity: String
        let durationSeconds: Int
        let distanceMiles: Double
        let caloriesBurned: Int
        let averageHeartRate: Int
        let notes: String
        let performedAt: Date
    }
}

struct LoadoutExportDocument: Transferable {
    let jsonData: Data
    let filename: String

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .json) { document in
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent(document.filename)
            try document.jsonData.write(to: url, options: .atomic)
            return SentTransferredFile(url)
        }
    }
}

enum DataExporter {
    static func buildExportDocument(
        templates: [WorkoutTemplate],
        sessions: [WorkoutSession],
        macroEntries: [MacroLogEntry],
        savedMeals: [SavedMeal],
        dailyTargets: [DailyTargets],
        habits: [HabitItem],
        cardioLogs: [CardioLog] = []
    ) -> LoadoutExportDocument? {
        let payload = LoadoutExportPayload(
            exportedAt: .now,
            appVersion: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0",
            templates: templates.map { template in
                .init(
                    id: template.id,
                    name: template.name,
                    notes: template.notes,
                    createdAt: template.createdAt,
                    exercises: template.sortedExercises.map { ex in
                        .init(
                            id: ex.id,
                            name: ex.name,
                            muscleGroup: ex.muscleGroup,
                            orderIndex: ex.orderIndex,
                            defaultSets: ex.defaultSets,
                            defaultReps: ex.defaultReps,
                            defaultRestSeconds: ex.defaultRestSeconds,
                            supersetGroupId: ex.supersetGroupId
                        )
                    }
                )
            },
            sessions: sessions.map { session in
                .init(
                    id: session.id,
                    name: session.name,
                    startedAt: session.startedAt,
                    completedAt: session.completedAt,
                    notes: session.notes,
                    isCompleted: session.isCompleted,
                    exercises: session.sortedExercises.map { ex in
                        .init(
                            id: ex.id,
                            name: ex.name,
                            orderIndex: ex.orderIndex,
                            restSeconds: ex.restSeconds,
                            supersetGroupId: ex.supersetGroupId,
                            sets: ex.sortedSets.map { set in
                                .init(
                                    id: set.id,
                                    orderIndex: set.orderIndex,
                                    weight: set.weight,
                                    reps: set.reps,
                                    isCompleted: set.isCompleted,
                                    completedAt: set.completedAt,
                                    tag: set.tag.rawValue
                                )
                            }
                        )
                    }
                )
            },
            macroEntries: macroEntries.map { entry in
                .init(
                    id: entry.id,
                    name: entry.name,
                    calories: entry.calories,
                    protein: entry.protein,
                    carbs: entry.carbs,
                    fats: entry.fats,
                    loggedAt: entry.loggedAt
                )
            },
            savedMeals: savedMeals.map { meal in
                .init(
                    id: meal.id,
                    name: meal.name,
                    calories: meal.calories,
                    protein: meal.protein,
                    carbs: meal.carbs,
                    fats: meal.fats,
                    isFavorite: meal.isFavorite,
                    createdAt: meal.createdAt
                )
            },
            dailyTargets: dailyTargets.map { target in
                .init(
                    id: target.id,
                    calories: target.calories,
                    protein: target.protein,
                    carbs: target.carbs,
                    fats: target.fats,
                    updatedAt: target.updatedAt
                )
            },
            habits: habits.map { habit in
                .init(
                    id: habit.id,
                    title: habit.title,
                    iconName: habit.iconName,
                    colorName: habit.colorName,
                    orderIndex: habit.orderIndex,
                    completionDates: habit.completionDates,
                    createdAt: habit.createdAt
                )
            },
            cardioLogs: cardioLogs.map { log in
                .init(
                    id: log.id,
                    activity: log.activity.rawValue,
                    durationSeconds: log.durationSeconds,
                    distanceMiles: log.distanceMiles,
                    caloriesBurned: log.caloriesBurned,
                    averageHeartRate: log.averageHeartRate,
                    notes: log.notes,
                    performedAt: log.performedAt
                )
            }
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601

        guard let data = try? encoder.encode(payload) else { return nil }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let filename = "Loadout-Backup-\(formatter.string(from: .now)).json"
        return LoadoutExportDocument(jsonData: data, filename: filename)
    }
}
