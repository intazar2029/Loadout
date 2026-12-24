import SwiftData
import SwiftUI

struct TodayView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \HabitItem.orderIndex) private var habits: [HabitItem]
    @Query(sort: \MacroLogEntry.loggedAt, order: .reverse) private var macroEntries: [MacroLogEntry]
    @Query private var targetsList: [DailyTargets]
    @Query(filter: #Predicate<WorkoutSession> { $0.isCompleted }, sort: \WorkoutSession.completedAt, order: .reverse)
    private var completedSessions: [WorkoutSession]

    let onStartWorkout: () -> Void
    let onLogMeal: () -> Void
    let onOpenFocus: () -> Void
    let highlightHabitsToken: Int

    @State private var showAddHabit = false
    @State private var newHabitTitle = ""
    @State private var newHabitIcon = "checkmark.circle.fill"
    @State private var newHabitColor = "orange"

    private let iconOptions = ["checkmark.circle.fill", "bolt.fill", "drop.fill", "moon.stars.fill", "figure.walk", "figure.cooldown", "book.fill", "heart.fill"]
    private let colorOptions = ["orange", "blue", "indigo", "green", "teal", "pink"]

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
                    VStack(alignment: .leading, spacing: 18) {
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
                .onChange(of: highlightHabitsToken) { _, _ in
                    withAnimation {
                        proxy.scrollTo("habits-section", anchor: .top)
                    }
                }
            }
            .navigationTitle("Loadout")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddHabit = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                    }
                    .accessibilityLabel("Add Habit")
                }
            }
            .sheet(isPresented: $showAddHabit) {
                addHabitSheet
            }
        }
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(Date.now, format: .dateTime.weekday(.wide).month(.wide).day())
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
            Text(greeting)
                .font(.title2.weight(.bold))
        }
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: .now)
        switch hour {
        case 0..<12: return "Ready to train this morning."
        case 12..<17: return "Keep the momentum rolling."
        default: return "Finish today strong."
        }
    }

    private var quickActionsRow: some View {
        HStack(spacing: 10) {
            quickActionButton(title: "Workout", icon: "dumbbell.fill", color: .orange, action: onStartWorkout)
            quickActionButton(title: "Log Meal", icon: "fork.knife", color: .green, action: onLogMeal)
            quickActionButton(title: "Focus", icon: "timer", color: .indigo, action: onOpenFocus)
        }
    }

    private func quickActionButton(title: String, icon: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(color)
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var macroSnapshotCard: some View {
        Button(action: onLogMeal) {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Today's Fuel")
                        .font(.headline)
                        .foregroundStyle(.primary)
                    HStack(spacing: 16) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(todayCalories)")
                                .font(.title3.weight(.bold).monospacedDigit())
                                .foregroundStyle(.orange)
                            Text("of \(targets.calories) kcal")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(Int(todayProtein))g")
                                .font(.title3.weight(.bold).monospacedDigit())
                                .foregroundStyle(.blue)
                            Text("of \(Int(targets.protein))g protein")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(16)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var habitsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Daily Habits")
                    .font(.headline)
                Spacer()
                Text("\(completedHabitsCount)/\(habits.count)")
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(completedHabitsCount == habits.count && !habits.isEmpty ? .green : .secondary)
            }

            if habits.isEmpty {
                ContentUnavailableView(
                    "No Habits Yet",
                    systemImage: "checklist",
                    description: Text("Tap + to add daily habits like creatine, water, or sleep.")
                )
                .padding(.vertical, 12)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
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
                                        .foregroundStyle(done ? color : .secondary)

                                    Image(systemName: habit.iconName)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(color)
                                        .frame(width: 24)

                                    Text(habit.title)
                                        .font(.body.weight(.medium))
                                        .foregroundStyle(done ? .secondary : .primary)
                                        .strikethrough(done)

                                    Spacer()

                                    if habit.currentStreak > 0 {
                                        Label("\(habit.currentStreak)", systemImage: "flame.fill")
                                            .font(.caption.weight(.bold).monospacedDigit())
                                            .foregroundStyle(.orange)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(Color.orange.opacity(0.14), in: Capsule())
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
                                .padding(.leading, 52)
                        }
                    }
                }
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
        }
    }

    private var recentWorkoutCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Latest Session")
                .font(.headline)

            if let latest = completedSessions.first {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(latest.name)
                            .font(.body.weight(.semibold))
                        Spacer()
                        if let completed = latest.completedAt {
                            Text(completed, format: .dateTime.month(.abbreviated).day())
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    HStack(spacing: 16) {
                        Label("\(Int(latest.totalWorkingVolume)) lb", systemImage: "scalemass.fill")
                        Label("\(latest.completedWorkingSetsCount) sets", systemImage: "checkmark.square")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    if !latest.notes.isEmpty {
                        Text(latest.notes)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            } else {
                Text("Complete your first workout to see your latest summary here.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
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
                                        newHabitIcon == icon ? habitColor(named: newHabitColor).opacity(0.22) : Color(.secondarySystemFill),
                                        in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    )
                                    .foregroundStyle(newHabitIcon == icon ? habitColor(named: newHabitColor) : .primary)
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
            .navigationTitle("New Habit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        showAddHabit = false
                    }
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
        case "blue": return .blue
        case "indigo": return .indigo
        case "green": return .green
        case "teal": return .teal
        case "pink": return .pink
        default: return .orange
        }
    }
}
