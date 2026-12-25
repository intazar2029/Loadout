import SwiftData
import SwiftUI

struct TodayView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \HabitItem.orderIndex) private var habits: [HabitItem]
    @Query(sort: \MacroLogEntry.loggedAt, order: .reverse) private var macroEntries: [MacroLogEntry]
    @Query private var targetsList: [DailyTargets]
    @Query(filter: #Predicate<WorkoutSession> { $0.isCompleted }, sort: \WorkoutSession.completedAt, order: .reverse)
    private var completedSessions: [WorkoutSession]
    @Query(sort: \CardioLog.performedAt, order: .reverse)
    private var cardioLogs: [CardioLog]

    let onStartWorkout: () -> Void
    let onLogMeal: () -> Void
    let onOpenFocus: () -> Void
    let highlightHabitsToken: Int

    @State private var showAddHabit = false
    @State private var newHabitTitle = ""
    @State private var newHabitIcon = "checkmark.circle.fill"
    @State private var newHabitColor = "red"
    @State private var sessionToDelete: WorkoutSession?
    @State private var showLogCardio = false
    @State private var cardioToEdit: CardioLog?

    private let iconOptions = ["checkmark.circle.fill", "bolt.fill", "drop.fill", "moon.stars.fill", "figure.walk", "figure.cooldown", "book.fill", "heart.fill"]
    private let colorOptions = ["red", "cyan", "violet", "green", "rose", "white"]

    private var todayEntries: [MacroLogEntry] {
        macroEntries.filter { Calendar.current.isDateInToday($0.loggedAt) }
    }

    private var todayCalories: Int {
        todayEntries.reduce(0) { $0 + $1.calories }
    }

    private var todayProtein: Double {
        todayEntries.reduce(0) { $0 + $1.protein }
    }

    private var targets: DailyTargets {
        targetsList.first ?? DailyTargets()
    }

    private var completedHabitsCount: Int {
        habits.filter { $0.isCompleted(on: .now) }.count
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        headerSection
                        quickActionsRow
                        macroSnapshotCard
                        habitsSection
                            .id("habits-section")
                        recentWorkoutCard
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 120)
                }
                .background(TacticalBackground())
                .onChange(of: highlightHabitsToken) { _, _ in
                    withAnimation {
                        proxy.scrollTo("habits-section", anchor: .top)
                    }
                }
            }
            .navigationTitle("LOADOUT")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddHabit = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .foregroundStyle(LoadoutTheme.crimson)
                    }
                    .accessibilityLabel("Add Habit")
                }
            }
            .sheet(isPresented: $showAddHabit) {
                addHabitSheet
                    .preferredColorScheme(.dark)
            }
            .sheet(isPresented: $showLogCardio) {
                LogCardioSheet()
                    .preferredColorScheme(.dark)
            }
            .sheet(item: $cardioToEdit) { log in
                LogCardioSheet(existing: log)
                    .preferredColorScheme(.dark)
            }
            .alert("Delete Workout?", isPresented: Binding(
                get: { sessionToDelete != nil },
                set: { if !$0 { sessionToDelete = nil } }
            )) {
                Button("Cancel", role: .cancel) { sessionToDelete = nil }
                Button("Delete", role: .destructive) {
                    if let target = sessionToDelete {
                        modelContext.delete(target)
                        try? modelContext.save()
                    }
                    sessionToDelete = nil
                }
            } message: {
                Text("This permanently deletes \"\(sessionToDelete?.name ?? "this workout")\" and all logged sets.")
            }
        }
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Circle()
                    .fill(LoadoutTheme.crimson)
                    .frame(width: 7, height: 7)
                    .shadow(color: LoadoutTheme.crimson, radius: 5)
                Text(Date.now, format: .dateTime.weekday(.wide).month(.abbreviated).day())
                    .font(.caption.weight(.bold))
                    .tracking(1.3)
                    .textCase(.uppercase)
                    .foregroundStyle(LoadoutTheme.pulseRed)
            }
            Text(greeting)
                .font(.title2.weight(.heavy))
                .foregroundStyle(.white)
        }
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: .now)
        switch hour {
        case 0..<12: return "Systems online. Train hard."
        case 12..<17: return "Momentum locked in."
        default: return "Execute the finish."
        }
    }

    private var quickActionsRow: some View {
        HStack(spacing: 10) {
            quickActionButton(title: "WORKOUT", icon: "dumbbell.fill", color: LoadoutTheme.crimson, action: onStartWorkout)
            quickActionButton(title: "FUEL", icon: "flame.fill", color: LoadoutTheme.neonRose, action: onLogMeal)
            quickActionButton(title: "FOCUS", icon: "timer", color: LoadoutTheme.cyberCyan, action: onOpenFocus)
        }
    }

    private func quickActionButton(title: String, icon: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(color)
                    .shadow(color: color.opacity(0.6), radius: 6)
                Text(title)
                    .font(.system(size: 11, weight: .heavy))
                    .tracking(1.1)
                    .foregroundStyle(.white)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .hudCard(cornerRadius: 16, accent: color, glowing: color == LoadoutTheme.crimson)
        }
        .buttonStyle(.plain)
    }

    private var macroSnapshotCard: some View {
        Button(action: onLogMeal) {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    HUDSectionHeader(title: "Fuel Telemetry")
                    HStack(spacing: 22) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(todayCalories)")
                                .font(.title2.weight(.heavy).monospacedDigit())
                                .foregroundStyle(LoadoutTheme.crimson)
                            Text("OF \(targets.calories) KCAL")
                                .font(.system(size: 10, weight: .bold))
                                .tracking(0.8)
                                .foregroundStyle(.white.opacity(0.5))
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(Int(todayProtein))g")
                                .font(.title2.weight(.heavy).monospacedDigit())
                                .foregroundStyle(LoadoutTheme.neonRose)
                            Text("OF \(Int(targets.protein))G PRO")
                                .font(.system(size: 10, weight: .bold))
                                .tracking(0.8)
                                .foregroundStyle(.white.opacity(0.5))
                        }
                    }
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(LoadoutTheme.pulseRed.opacity(0.8))
            }
            .padding(16)
            .hudCard(cornerRadius: 18)
        }
        .buttonStyle(.plain)
    }

    private var habitsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HUDSectionHeader(
                title: "Daily Protocol",
                trailing: "\(completedHabitsCount)/\(habits.count)"
            )

            if habits.isEmpty {
                ContentUnavailableView(
                    "No Habits Yet",
                    systemImage: "checklist",
                    description: Text("Tap + to add daily habits like creatine, water, or sleep.")
                )
                .padding(.vertical, 12)
                .hudCard(cornerRadius: 18)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(habits.enumerated()), id: \.element.id) { index, habit in
                        let done = habit.isCompleted(on: .now)
                        let color = habitColor(named: habit.colorName)
                        HStack(spacing: 12) {
                            Button {
                                withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                                    habit.toggle(on: .now)
                                    try? modelContext.save()
                                }
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: done ? "checkmark.circle.fill" : "circle")
                                        .font(.title2)
                                        .foregroundStyle(done ? color : .white.opacity(0.32))
                                        .shadow(color: done ? color.opacity(0.55) : .clear, radius: 5)

                                    Image(systemName: habit.iconName)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(color)
                                        .frame(width: 24)

                                    Text(habit.title)
                                        .font(.body.weight(.semibold))
                                        .foregroundStyle(done ? .white.opacity(0.45) : .white)
                                        .strikethrough(done)

                                    Spacer()

                                    if habit.currentStreak > 0 {
                                        Label("\(habit.currentStreak)", systemImage: "flame.fill")
                                            .font(.caption.weight(.heavy).monospacedDigit())
                                            .foregroundStyle(LoadoutTheme.pulseRed)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(LoadoutTheme.crimson.opacity(0.18), in: Capsule())
                                            .overlay(Capsule().stroke(LoadoutTheme.crimson.opacity(0.4), lineWidth: 0.75))
                                    }
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .contextMenu {
                            Button(role: .destructive) {
                                modelContext.delete(habit)
                                try? modelContext.save()
                            } label: {
                                Label("Delete Habit", systemImage: "trash")
                            }
                        }

                        if index < habits.count - 1 {
                            Divider()
                                .overlay(Color.white.opacity(0.07))
                                .padding(.leading, 52)
                        }
                    }
                }
                .hudCard(cornerRadius: 18)
            }
        }
    }

    private var todayCardioMinutes: Int {
        let totalSecs = cardioLogs
            .filter { Calendar.current.isDateInToday($0.performedAt) }
            .reduce(0) { $0 + $1.durationSeconds }
        return totalSecs / 60
    }

    private var recentWorkoutCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HUDSectionHeader(title: "Latest Session")

            if let latest = completedSessions.first {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(latest.name)
                            .font(.headline.weight(.bold))
                            .foregroundStyle(.white)
                        Spacer()
                        if let completed = latest.completedAt {
                            Text(completed, format: .dateTime.month(.abbreviated).day())
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(LoadoutTheme.pulseRed)
                        }
                        Button {
                            sessionToDelete = latest
                        } label: {
                            Image(systemName: "trash")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.55))
                                .padding(6)
                                .background(Color.white.opacity(0.06), in: Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Delete Latest Workout")
                    }
                    HStack(spacing: 16) {
                        Label("\(Int(latest.totalWorkingVolume)) lb", systemImage: "scalemass.fill")
                        Label("\(latest.completedWorkingSetsCount) sets", systemImage: "checkmark.square")
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.65))
                    if !latest.notes.isEmpty {
                        Text(latest.notes)
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.55))
                            .lineLimit(2)
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .hudCard(cornerRadius: 18)
                .contextMenu {
                    Button(role: .destructive) {
                        sessionToDelete = latest
                    } label: {
                        Label("Delete Workout", systemImage: "trash")
                    }
                }
            } else {
                Text("Complete your first workout to populate telemetry here.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.55))
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .hudCard(cornerRadius: 18)
            }

            HStack(spacing: 12) {
                if let latestCardio = cardioLogs.first {
                    Button {
                        cardioToEdit = latestCardio
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: latestCardio.activity.systemImage)
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(LoadoutTheme.cyberCyan)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(latestCardio.activity.displayName) · \(latestCardio.formattedDuration)")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(.white)
                                Text(todayCardioMinutes > 0 ? "\(todayCardioMinutes) min cardio today" : latestCardio.performedAt.formatted(date: .abbreviated, time: .omitted))
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.55))
                            }
                            Spacer()
                        }
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button(role: .destructive) {
                            modelContext.delete(latestCardio)
                            try? modelContext.save()
                        } label: {
                            Label("Delete Cardio", systemImage: "trash")
                        }
                    }
                } else {
                    Label("No cardio logged yet", systemImage: "figure.run")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.55))
                    Spacer()
                }

                Button("+ Cardio") {
                    showLogCardio = true
                }
                .font(.caption.weight(.heavy))
                .buttonStyle(.borderedProminent)
                .tint(LoadoutTheme.cyberCyan)
                .controlSize(.small)
            }
            .padding(14)
            .hudCard(cornerRadius: 18, accent: LoadoutTheme.cyberCyan)
        }
    }

    private var addHabitSheet: some View {
        NavigationStack {
            Form {
                Section("Habit Details") {
                    TextField("Habit title (e.g., Creatine 5g)", text: $newHabitTitle)
                }

                Section("Icon") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 12) {
                        ForEach(iconOptions, id: \.self) { icon in
                            Button {
                                newHabitIcon = icon
                            } label: {
                                Image(systemName: icon)
                                    .font(.title3)
                                    .frame(maxWidth: .infinity, minHeight: 44)
                                    .background(
                                        newHabitIcon == icon ? habitColor(named: newHabitColor).opacity(0.24) : LoadoutTheme.elevated,
                                        in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    )
                                    .foregroundStyle(newHabitIcon == icon ? habitColor(named: newHabitColor) : .white)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("Color") {
                    HStack(spacing: 12) {
                        ForEach(colorOptions, id: \.self) { name in
                            Button {
                                newHabitColor = name
                            } label: {
                                Circle()
                                    .fill(habitColor(named: name))
                                    .frame(width: 30, height: 30)
                                    .overlay(
                                        Circle()
                                            .stroke(.white, lineWidth: newHabitColor == name ? 3 : 0)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .tacticalListStyle()
            .navigationTitle("New Habit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showAddHabit = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let trimmed = newHabitTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else { return }
                        let habit = HabitItem(
                            title: trimmed,
                            iconName: newHabitIcon,
                            colorName: newHabitColor,
                            orderIndex: habits.count
                        )
                        modelContext.insert(habit)
                        try? modelContext.save()
                        newHabitTitle = ""
                        showAddHabit = false
                    }
                    .disabled(newHabitTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func habitColor(named name: String) -> Color {
        switch name {
        case "cyan", "blue": return LoadoutTheme.cyberCyan
        case "violet", "indigo": return LoadoutTheme.plasmaViolet
        case "green", "teal": return LoadoutTheme.signalGreen
        case "rose", "pink": return LoadoutTheme.neonRose
        case "white": return .white
        default: return LoadoutTheme.crimson
        }
    }
}
