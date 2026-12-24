import SwiftData
import SwiftUI

enum LoadoutTab: Hashable {
    case today
    case workout
    case macros
    case progress
    case focus
}

struct RootTabView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(LiveActivityManager.self) private var timerManager
    @Query(filter: #Predicate<WorkoutSession> { !$0.isCompleted }, sort: \WorkoutSession.startedAt, order: .reverse)
    private var activeSessions: [WorkoutSession]

    @Binding var pendingDeepLink: DeepLink?

    @State private var selectedTab: LoadoutTab = .today
    @State private var activeSessionToShow: WorkoutSession?
    @State private var showQuickMealFromLink = false
    @State private var highlightHabitsToken = 0
    @State private var hasSeeded = false

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                TodayView(
                    onStartWorkout: { startOrResumeQuickWorkout() },
                    onLogMeal: {
                        selectedTab = .macros
                        showQuickMealFromLink = true
                    },
                    onOpenFocus: { selectedTab = .focus },
                    highlightHabitsToken: highlightHabitsToken
                )
                .tabItem {
                    Label("Today", systemImage: "bolt.fill")
                }
                .tag(LoadoutTab.today)

                TemplatesView(activeSessionToShow: $activeSessionToShow)
                    .tabItem {
                        Label("Workout", systemImage: "dumbbell.fill")
                    }
                    .tag(LoadoutTab.workout)

                MacrosView(presentQuickAddFromLink: $showQuickMealFromLink)
                    .tabItem {
                        Label("Macros", systemImage: "flame.fill")
                    }
                    .tag(LoadoutTab.macros)

                AnalyticsProgressView()
                    .tabItem {
                        Label("Progress", systemImage: "waveform.path.ecg")
                    }
                    .tag(LoadoutTab.progress)

                FocusTimerView()
                    .tabItem {
                        Label("Focus", systemImage: "timer")
                    }
                    .tag(LoadoutTab.focus)
            }
            .tint(LoadoutTheme.crimson)
            .toolbarBackground(LoadoutTheme.void.opacity(0.92), for: .tabBar)
            .toolbarBackground(.visible, for: .tabBar)

            if timerManager.activeState != nil {
                FloatingRestBar()
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.32, dampingFraction: 0.85), value: timerManager.activeState != nil)
        .sheet(item: $activeSessionToShow) { session in
            NavigationStack {
                WorkoutLoggerView(session: session)
            }
            .environment(timerManager)
            .preferredColorScheme(.dark)
            .tint(LoadoutTheme.crimson)
            .interactiveDismissDisabled(false)
        }
        .task {
            if !hasSeeded {
                hasSeeded = true
                SeedData.seedIfNeeded(context: modelContext)
            }
        }
        .onChange(of: pendingDeepLink) { _, newLink in
            guard let link = newLink else { return }
            handle(deepLink: link)
            pendingDeepLink = nil
        }
    }

    private func handle(deepLink: DeepLink) {
        switch deepLink {
        case .startWorkout:
            selectedTab = .workout
            startOrResumeQuickWorkout()
        case .logMeal:
            selectedTab = .macros
            showQuickMealFromLink = true
        case .habits:
            selectedTab = .today
            highlightHabitsToken += 1
        case .focus:
            selectedTab = .focus
        }
    }

    private func startOrResumeQuickWorkout() {
        if let existing = activeSessions.first {
            activeSessionToShow = existing
            return
        }
        let session = WorkoutSession(name: "Quick Workout", startedAt: .now, isCompleted: false)
        modelContext.insert(session)
        try? modelContext.save()
        activeSessionToShow = session
    }
}
