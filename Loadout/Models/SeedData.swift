import Foundation
import SwiftData

@MainActor
enum SeedData {
    static func seedIfNeeded(context: ModelContext) {
        do {
            let templateCount = try context.fetchCount(FetchDescriptor<WorkoutTemplate>())
            if templateCount == 0 {
                seedTemplates(context: context)
            }

            let targetsCount = try context.fetchCount(FetchDescriptor<DailyTargets>())
            if targetsCount == 0 {
                context.insert(DailyTargets(calories: 2400, protein: 180, carbs: 240, fats: 70))
            }

            let mealsCount = try context.fetchCount(FetchDescriptor<SavedMeal>())
            if mealsCount == 0 {
                seedSavedMeals(context: context)
            }

            let habitsCount = try context.fetchCount(FetchDescriptor<HabitItem>())
            if habitsCount == 0 {
                seedHabits(context: context)
            }

            try context.save()
        } catch {
            print("Loadout seed warning: \(error.localizedDescription)")
        }
    }

    static func seedTemplates(context: ModelContext) {
        let push = WorkoutTemplate(name: "Push", notes: "Chest, shoulders, and triceps")
        let pushExercises = [
            TemplateExercise(name: "Barbell Bench Press", muscleGroup: "Chest", orderIndex: 0, defaultSets: 4, defaultReps: 6, defaultRestSeconds: 120, template: push),
            TemplateExercise(name: "Overhead Press", muscleGroup: "Shoulders", orderIndex: 1, defaultSets: 3, defaultReps: 8, defaultRestSeconds: 90, template: push),
            TemplateExercise(name: "Incline Dumbbell Press", muscleGroup: "Chest", orderIndex: 2, defaultSets: 3, defaultReps: 10, defaultRestSeconds: 90, template: push),
            TemplateExercise(name: "Lateral Raise", muscleGroup: "Shoulders", orderIndex: 3, defaultSets: 3, defaultReps: 15, defaultRestSeconds: 60, template: push),
            TemplateExercise(name: "Tricep Rope Pushdown", muscleGroup: "Triceps", orderIndex: 4, defaultSets: 3, defaultReps: 12, defaultRestSeconds: 60, template: push)
        ]
        push.exercises = pushExercises
        context.insert(push)

        let pull = WorkoutTemplate(name: "Pull", notes: "Back, rear delts, and biceps")
        let pullExercises = [
            TemplateExercise(name: "Barbell Row", muscleGroup: "Back", orderIndex: 0, defaultSets: 4, defaultReps: 8, defaultRestSeconds: 120, template: pull),
            TemplateExercise(name: "Lat Pulldown", muscleGroup: "Back", orderIndex: 1, defaultSets: 3, defaultReps: 10, defaultRestSeconds: 90, template: pull),
            TemplateExercise(name: "Seated Cable Row", muscleGroup: "Back", orderIndex: 2, defaultSets: 3, defaultReps: 10, defaultRestSeconds: 90, template: pull),
            TemplateExercise(name: "Face Pull", muscleGroup: "Shoulders", orderIndex: 3, defaultSets: 3, defaultReps: 15, defaultRestSeconds: 60, template: pull),
            TemplateExercise(name: "Barbell Curl", muscleGroup: "Biceps", orderIndex: 4, defaultSets: 3, defaultReps: 10, defaultRestSeconds: 60, template: pull)
        ]
        pull.exercises = pullExercises
        context.insert(pull)

        let legs = WorkoutTemplate(name: "Legs", notes: "Quads, hamstrings, glutes, and calves")
        let legsExercises = [
            TemplateExercise(name: "Barbell Back Squat", muscleGroup: "Legs", orderIndex: 0, defaultSets: 4, defaultReps: 5, defaultRestSeconds: 150, template: legs),
            TemplateExercise(name: "Romanian Deadlift", muscleGroup: "Legs", orderIndex: 1, defaultSets: 3, defaultReps: 8, defaultRestSeconds: 120, template: legs),
            TemplateExercise(name: "Walking Lunge", muscleGroup: "Legs", orderIndex: 2, defaultSets: 3, defaultReps: 12, defaultRestSeconds: 90, template: legs),
            TemplateExercise(name: "Hamstring Curl", muscleGroup: "Legs", orderIndex: 3, defaultSets: 3, defaultReps: 12, defaultRestSeconds: 60, template: legs),
            TemplateExercise(name: "Standing Calf Raise", muscleGroup: "Legs", orderIndex: 4, defaultSets: 4, defaultReps: 15, defaultRestSeconds: 60, template: legs)
        ]
        legs.exercises = legsExercises
        context.insert(legs)
    }

    static func seedSavedMeals(context: ModelContext) {
        let meals = [
            SavedMeal(name: "Chicken & Rice Bowl", calories: 640, protein: 52, carbs: 68, fats: 14, isFavorite: true),
            SavedMeal(name: "Whey Protein Shake", calories: 160, protein: 30, carbs: 4, fats: 2, isFavorite: true),
            SavedMeal(name: "Greek Yogurt Parfait", calories: 320, protein: 26, carbs: 38, fats: 7, isFavorite: true),
            SavedMeal(name: "Eggs & Sourdough Toast", calories: 450, protein: 26, carbs: 34, fats: 22, isFavorite: false)
        ]
        for meal in meals {
            context.insert(meal)
        }
    }

    static func seedHabits(context: ModelContext) {
        let habits = [
            HabitItem(title: "Creatine 5g", iconName: "bolt.fill", colorName: "orange", orderIndex: 0),
            HabitItem(title: "Hydration 3L", iconName: "drop.fill", colorName: "blue", orderIndex: 1),
            HabitItem(title: "Sleep 8h", iconName: "moon.stars.fill", colorName: "indigo", orderIndex: 2),
            HabitItem(title: "10,000 Steps", iconName: "figure.walk", colorName: "green", orderIndex: 3),
            HabitItem(title: "Mobility 10 min", iconName: "figure.cooldown", colorName: "teal", orderIndex: 4)
        ]
        for habit in habits {
            context.insert(habit)
        }
    }

    static func seedDemoWorkoutHistory(context: ModelContext) {
        let calendar = Calendar.current
        let today = Date.now
        let sessionsSpec: [(daysAgo: Int, name: String, bench: Double, squat: Double, row: Double)] = [
            (28, "Upper & Lower Intro", 155, 205, 135),
            (21, "Push Strength", 160, 215, 140),
            (14, "Volume Week", 165, 225, 145),
            (7, "Progressive Overload", 170, 235, 150),
            (2, "Current Peak", 175, 245, 155)
        ]

        for spec in sessionsSpec {
            guard let started = calendar.date(byAdding: .day, value: -spec.daysAgo, to: today),
                  let completed = calendar.date(byAdding: .minute, value: 58, to: started) else { continue }

            let session = WorkoutSession(
                name: spec.name,
                startedAt: started,
                completedAt: completed,
                notes: "Demo session — felt solid on top sets.",
                isCompleted: true
            )

            let benchLog = ExerciseLog(name: "Barbell Bench Press", orderIndex: 0, restSeconds: 120, session: session)
            benchLog.sets = [
                SetLog(orderIndex: 0, weight: 95, reps: 8, isCompleted: true, completedAt: started, tag: .warmup, exercise: benchLog),
                SetLog(orderIndex: 1, weight: spec.bench, reps: 6, isCompleted: true, completedAt: started, tag: .working, exercise: benchLog),
                SetLog(orderIndex: 2, weight: spec.bench, reps: 6, isCompleted: true, completedAt: started, tag: .working, exercise: benchLog),
                SetLog(orderIndex: 3, weight: spec.bench, reps: 5, isCompleted: true, completedAt: started, tag: .working, exercise: benchLog)
            ]

            let squatLog = ExerciseLog(name: "Barbell Back Squat", orderIndex: 1, restSeconds: 150, session: session)
            squatLog.sets = [
                SetLog(orderIndex: 0, weight: 135, reps: 5, isCompleted: true, completedAt: started, tag: .warmup, exercise: squatLog),
                SetLog(orderIndex: 1, weight: spec.squat, reps: 5, isCompleted: true, completedAt: started, tag: .working, exercise: squatLog),
                SetLog(orderIndex: 2, weight: spec.squat, reps: 5, isCompleted: true, completedAt: started, tag: .working, exercise: squatLog),
                SetLog(orderIndex: 3, weight: spec.squat, reps: 5, isCompleted: true, completedAt: started, tag: .working, exercise: squatLog)
            ]

            let rowLog = ExerciseLog(name: "Barbell Row", orderIndex: 2, restSeconds: 90, session: session)
            rowLog.sets = [
                SetLog(orderIndex: 0, weight: spec.row, reps: 8, isCompleted: true, completedAt: started, tag: .working, exercise: rowLog),
                SetLog(orderIndex: 1, weight: spec.row, reps: 8, isCompleted: true, completedAt: started, tag: .working, exercise: rowLog),
                SetLog(orderIndex: 2, weight: spec.row, reps: 8, isCompleted: true, completedAt: started, tag: .working, exercise: rowLog)
            ]

            session.exercises = [benchLog, squatLog, rowLog]
            context.insert(session)
        }

        try? context.save()
    }
}
