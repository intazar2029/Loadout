import SwiftData
import SwiftUI

struct MacrosView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \MacroLogEntry.loggedAt, order: .reverse) private var allEntries: [MacroLogEntry]
    @Query(sort: \SavedMeal.createdAt, order: .reverse) private var savedMeals: [SavedMeal]
    @Query private var targetsList: [DailyTargets]

    @Binding var presentQuickAddFromLink: Bool

    @State private var showQuickAdd = false
    @State private var showTargetsSheet = false
    @State private var showNewSavedMeal = false
    @State private var favoritesOnly = false

    private var targets: DailyTargets {
        targetsList.first ?? DailyTargets()
    }

    private var todayEntries: [MacroLogEntry] {
        allEntries.filter { Calendar.current.isDateInToday($0.loggedAt) }
    }

    private var totalCalories: Int { todayEntries.reduce(0) { $0 + $1.calories } }
    private var totalProtein: Double { todayEntries.reduce(0) { $0 + $1.protein } }
    private var totalCarbs: Double { todayEntries.reduce(0) { $0 + $1.carbs } }
    private var totalFats: Double { todayEntries.reduce(0) { $0 + $1.fats } }

    private var filteredMeals: [SavedMeal] {
        favoritesOnly ? savedMeals.filter(\.isFavorite) : savedMeals
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ringsGrid
                        .listRowInsets(EdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12))
                        .listRowBackground(LoadoutTheme.surface)
                }

                Section {
                    Button {
                        showQuickAdd = true
                    } label: {
                        Label("QUICK ADD CALORIES & PROTEIN", systemImage: "bolt.fill")
                            .font(.subheadline.weight(.heavy))
                            .tracking(0.8)
                            .foregroundStyle(LoadoutTheme.crimson)
                    }
                    .listRowBackground(LoadoutTheme.surface)
                }

                Section {
                    if filteredMeals.isEmpty {
                        Text(favoritesOnly ? "No favorite meals yet." : "Save meals for one-tap logging.")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.55))
                            .listRowBackground(LoadoutTheme.surface)
                    } else {
                        ForEach(filteredMeals) { meal in
                            HStack(spacing: 12) {
                                Button {
                                    meal.isFavorite.toggle()
                                    try? modelContext.save()
                                } label: {
                                    Image(systemName: meal.isFavorite ? "star.fill" : "star")
                                        .foregroundStyle(meal.isFavorite ? LoadoutTheme.pulseRed : .white.opacity(0.35))
                                }
                                .buttonStyle(.plain)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(meal.name)
                                        .font(.body.weight(.semibold))
                                        .foregroundStyle(.white)
                                    Text("\(meal.calories) kcal · P \(Int(meal.protein))g · C \(Int(meal.carbs))g · F \(Int(meal.fats))g")
                                        .font(.caption)
                                        .foregroundStyle(.white.opacity(0.55))
                                }

                                Spacer()

                                Button("LOG") {
                                    let entry = MacroLogEntry(
                                        name: meal.name,
                                        calories: meal.calories,
                                        protein: meal.protein,
                                        carbs: meal.carbs,
                                        fats: meal.fats,
                                        loggedAt: .now
                                    )
                                    modelContext.insert(entry)
                                    try? modelContext.save()
                                }
                                .font(.caption.weight(.heavy))
                                .buttonStyle(.borderedProminent)
                                .tint(LoadoutTheme.crimson)
                                .controlSize(.small)
                            }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    modelContext.delete(meal)
                                    try? modelContext.save()
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                            .listRowBackground(LoadoutTheme.surface)
                        }
                    }
                } header: {
                    HStack {
                        Text("Saved Meals")
                        Spacer()
                        Picker("Filter", selection: $favoritesOnly) {
                            Text("All").tag(false)
                            Text("Favorites").tag(true)
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 150)
                        .textCase(nil)
                    }
                }

                Section("Today's Log") {
                    if todayEntries.isEmpty {
                        Text("Nothing logged today yet.")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.55))
                            .listRowBackground(LoadoutTheme.surface)
                    } else {
                        ForEach(todayEntries) { entry in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(entry.name)
                                        .font(.body.weight(.semibold))
                                        .foregroundStyle(.white)
                                    Text(entry.loggedAt, format: .dateTime.hour().minute())
                                        .font(.caption)
                                        .foregroundStyle(.white.opacity(0.5))
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 2) {
                                    Text("\(entry.calories) kcal")
                                        .font(.subheadline.weight(.bold).monospacedDigit())
                                        .foregroundStyle(LoadoutTheme.pulseRed)
                                    Text("P \(Int(entry.protein))g · C \(Int(entry.carbs))g · F \(Int(entry.fats))g")
                                        .font(.caption2)
                                        .foregroundStyle(.white.opacity(0.55))
                                }
                            }
                            .listRowBackground(LoadoutTheme.surface)
                        }
                        .onDelete { offsets in
                            for index in offsets {
                                modelContext.delete(todayEntries[index])
                            }
                            try? modelContext.save()
                        }
                    }
                }
            }
            .tacticalListStyle()
            .contentMargins(.bottom, 90, for: .scrollContent)
            .navigationTitle("MACROS")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Targets") { showTargetsSheet = true }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            showQuickAdd = true
                        } label: {
                            Label("Quick Add Entry", systemImage: "bolt.fill")
                        }
                        Button {
                            showNewSavedMeal = true
                        } label: {
                            Label("New Saved Meal", systemImage: "star.circle")
                        }
                    } label: {
                        Image(systemName: "plus")
                            .foregroundStyle(LoadoutTheme.crimson)
                    }
                }
            }
            .sheet(isPresented: $showQuickAdd) {
                QuickAddMacroSheet()
                    .preferredColorScheme(.dark)
            }
            .sheet(isPresented: $showTargetsSheet) {
                EditTargetsSheet(existing: targetsList.first)
                    .preferredColorScheme(.dark)
            }
            .sheet(isPresented: $showNewSavedMeal) {
                NewSavedMealSheet()
                    .preferredColorScheme(.dark)
            }
            .onChange(of: presentQuickAddFromLink) { _, shouldOpen in
                if shouldOpen {
                    showQuickAdd = true
                    presentQuickAddFromLink = false
                }
            }
            .onAppear {
                if presentQuickAddFromLink {
                    showQuickAdd = true
                    presentQuickAddFromLink = false
                }
            }
        }
    }

    private var ringsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
            MacroRingCard(
                title: "CALORIES",
                current: Double(totalCalories),
                target: Double(max(1, targets.calories)),
                unit: "kcal",
                color: LoadoutTheme.crimson
            )
            MacroRingCard(
                title: "PROTEIN",
                current: totalProtein,
                target: max(1, targets.protein),
                unit: "g",
                color: LoadoutTheme.neonRose
            )
            MacroRingCard(
                title: "CARBS",
                current: totalCarbs,
                target: max(1, targets.carbs),
                unit: "g",
                color: LoadoutTheme.cyberCyan
            )
            MacroRingCard(
                title: "FATS",
                current: totalFats,
                target: max(1, targets.fats),
                unit: "g",
                color: LoadoutTheme.plasmaViolet
            )
        }
    }
}

private struct MacroRingCard: View {
    let title: String
    let current: Double
    let target: Double
    let unit: String
    let color: Color

    private var ratio: Double {
        min(1.0, max(0.0, current / target))
    }

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .stroke(color.opacity(0.18), lineWidth: 10)
                Circle()
                    .trim(from: 0, to: ratio)
                    .stroke(color, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .shadow(color: color.opacity(0.55), radius: 5)
                    .animation(.easeOut(duration: 0.4), value: ratio)
                VStack(spacing: 1) {
                    Text("\(Int(current))")
                        .font(.headline.weight(.heavy).monospacedDigit())
                        .foregroundStyle(.white)
                    Text("/ \(Int(target))")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.white.opacity(0.5))
                }
            }
            .frame(width: 82, height: 82)

            Text("\(title) (\(unit))")
                .font(.system(size: 10, weight: .bold))
                .tracking(0.8)
                .foregroundStyle(.white.opacity(0.7))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
    }
}

private struct QuickAddMacroSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var caloriesText = ""
    @State private var proteinText = ""
    @State private var carbsText = ""
    @State private var fatsText = ""
    @State private var alsoSaveMeal = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Quick Entry") {
                    TextField("Name (optional)", text: $name)
                    TextField("Calories (kcal)", text: $caloriesText)
                        .keyboardType(.numberPad)
                    TextField("Protein (g)", text: $proteinText)
                        .keyboardType(.decimalPad)
                }

                Section("Optional Macros") {
                    TextField("Carbs (g)", text: $carbsText)
                        .keyboardType(.decimalPad)
                    TextField("Fats (g)", text: $fatsText)
                        .keyboardType(.decimalPad)
                    Toggle("Also save as Favorite Meal", isOn: $alsoSaveMeal)
                }
            }
            .tacticalListStyle()
            .navigationTitle("Quick Add")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Log") {
                        let cals = Int(caloriesText) ?? 0
                        let prot = Double(proteinText) ?? 0
                        let carbs = Double(carbsText) ?? 0
                        let fats = Double(fatsText) ?? 0
                        let label = name.trimmingCharacters(in: .whitespacesAndNewlines)
                        let finalName = label.isEmpty ? "Quick Add" : label

                        let entry = MacroLogEntry(
                            name: finalName,
                            calories: cals,
                            protein: prot,
                            carbs: carbs,
                            fats: fats,
                            loggedAt: .now
                        )
                        modelContext.insert(entry)

                        if alsoSaveMeal {
                            let saved = SavedMeal(
                                name: finalName,
                                calories: cals,
                                protein: prot,
                                carbs: carbs,
                                fats: fats,
                                isFavorite: true
                            )
                            modelContext.insert(saved)
                        }

                        try? modelContext.save()
                        dismiss()
                    }
                    .disabled((Int(caloriesText) ?? 0) <= 0 && (Double(proteinText) ?? 0) <= 0)
                }
            }
        }
    }
}

private struct NewSavedMealSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var caloriesText = ""
    @State private var proteinText = ""
    @State private var carbsText = ""
    @State private var fatsText = ""
    @State private var isFavorite = true

    var body: some View {
        NavigationStack {
            Form {
                Section("Meal") {
                    TextField("Meal name", text: $name)
                    TextField("Calories (kcal)", text: $caloriesText)
                        .keyboardType(.numberPad)
                    TextField("Protein (g)", text: $proteinText)
                        .keyboardType(.decimalPad)
                    TextField("Carbs (g)", text: $carbsText)
                        .keyboardType(.decimalPad)
                    TextField("Fats (g)", text: $fatsText)
                        .keyboardType(.decimalPad)
                    Toggle("Favorite", isOn: $isFavorite)
                }
            }
            .tacticalListStyle()
            .navigationTitle("New Saved Meal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let meal = SavedMeal(
                            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                            calories: Int(caloriesText) ?? 0,
                            protein: Double(proteinText) ?? 0,
                            carbs: Double(carbsText) ?? 0,
                            fats: Double(fatsText) ?? 0,
                            isFavorite: isFavorite
                        )
                        modelContext.insert(meal)
                        try? modelContext.save()
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

private struct EditTargetsSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let existing: DailyTargets?

    @State private var calories = 2400
    @State private var protein = 180
    @State private var carbs = 240
    @State private var fats = 70

    var body: some View {
        NavigationStack {
            Form {
                Stepper("Calories: \(calories) kcal", value: $calories, in: 1000...6000, step: 50)
                Stepper("Protein: \(protein) g", value: $protein, in: 40...400, step: 5)
                Stepper("Carbs: \(carbs) g", value: $carbs, in: 20...800, step: 10)
                Stepper("Fats: \(fats) g", value: $fats, in: 20...250, step: 5)
            }
            .tacticalListStyle()
            .navigationTitle("Daily Targets")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if let existing {
                            existing.calories = calories
                            existing.protein = Double(protein)
                            existing.carbs = Double(carbs)
                            existing.fats = Double(fats)
                            existing.updatedAt = .now
                        } else {
                            modelContext.insert(
                                DailyTargets(
                                    calories: calories,
                                    protein: Double(protein),
                                    carbs: Double(carbs),
                                    fats: Double(fats)
                                )
                            )
                        }
                        try? modelContext.save()
                        dismiss()
                    }
                }
            }
            .onAppear {
                guard let existing else { return }
                calories = existing.calories
                protein = Int(existing.protein)
                carbs = Int(existing.carbs)
                fats = Int(existing.fats)
            }
        }
    }
}
