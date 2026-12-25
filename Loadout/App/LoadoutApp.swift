import SwiftData
import SwiftUI

@main
struct LoadoutApp: App {
    @State private var timerManager = LiveActivityManager()
    @State private var pendingDeepLink: DeepLink?
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootTabView(pendingDeepLink: $pendingDeepLink)
                .environment(timerManager)
                .preferredColorScheme(.dark)
                .tint(LoadoutTheme.crimson)
                .onOpenURL { url in
                    if let link = DeepLink(url: url) {
                        pendingDeepLink = link
                    }
                }
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase == .active {
                        timerManager.syncFromSystemActivities()
                    }
                }
        }
        .modelContainer(for: [
            WorkoutTemplate.self,
            TemplateExercise.self,
            WorkoutSession.self,
            ExerciseLog.self,
            SetLog.self,
            MacroLogEntry.self,
            SavedMeal.self,
            DailyTargets.self,
            HabitItem.self,
            CardioLog.self
        ])
    }
}
