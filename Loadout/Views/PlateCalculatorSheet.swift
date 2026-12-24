import SwiftUI

struct PlateCalculatorSheet: View {
    @Environment(\.dismiss) private var dismiss

    @State private var targetWeight: Double
    @State private var barWeight: Double = PlateCalculator.standardBarWeight

    let exerciseName: String

    init(exerciseName: String = "Barbell Load", initialWeight: Double = 135) {
        self.exerciseName = exerciseName
        _targetWeight = State(initialValue: max(45, initialWeight))
    }

    private var breakdown: PlateBreakdown {
        PlateCalculator.calculate(targetWeight: targetWeight, barWeight: barWeight)
    }

    private var warmups: [WarmupSetPlan] {
        PlateCalculator.warmupSets(workingWeight: targetWeight, barWeight: barWeight)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: 16) {
                        HStack(spacing: 16) {
                            Button {
                                targetWeight = max(barWeight, targetWeight - 5)
                                KeyboardHelper.dismiss()
                            } label: {
                                Image(systemName: "minus")
                                    .font(.title2.weight(.bold))
                                    .frame(width: 52, height: 52)
                                    .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    .foregroundStyle(.white)
                            }
                            .buttonStyle(.plain)

                            VStack(spacing: 4) {
                                WeightTextField(
                                    weight: $targetWeight,
                                    minWeight: barWeight,
                                    font: .system(size: 32, weight: .heavy, design: .rounded).monospacedDigit(),
                                    textColor: LoadoutTheme.pulseRed,
                                    unitLabel: nil,
                                    minWidth: 110,
                                    maxWidth: 170,
                                    cornerRadius: 12
                                )
                                Text("TOTAL WEIGHT (LB)")
                                    .font(.system(size: 10, weight: .bold))
                                    .tracking(1.1)
                                    .foregroundStyle(.white.opacity(0.5))
                            }
                            .frame(maxWidth: .infinity)

                            Button {
                                targetWeight += 5
                                KeyboardHelper.dismiss()
                            } label: {
                                Image(systemName: "plus")
                                    .font(.title2.weight(.bold))
                                    .frame(width: 52, height: 52)
                                    .background(LoadoutTheme.crimson.opacity(0.22), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    .foregroundStyle(LoadoutTheme.pulseRed)
                            }
                            .buttonStyle(.plain)
                        }

                        Picker("Bar Weight", selection: $barWeight) {
                            Text("45 lb Bar").tag(45.0)
                            Text("35 lb Bar").tag(35.0)
                            Text("25 lb Bar").tag(25.0)
                        }
                        .pickerStyle(.segmented)

                        BarbellGraphicView(platesPerSide: breakdown.flatPlatesPerSide)
                            .frame(height: 110)

                        if breakdown.remainderPerSide > 0.01 {
                            Label(
                                "Closest load: \(PlateCalculator.formatWeight(breakdown.achievedWeight)) lb (+\(PlateCalculator.formatWeight(breakdown.remainderPerSide)) lb/side short)",
                                systemImage: "exclamationmark.triangle.fill"
                            )
                            .font(.caption)
                            .foregroundStyle(LoadoutTheme.pulseRed)
                        }
                    }
                    .padding(.vertical, 6)
                    .listRowBackground(LoadoutTheme.surface)
                } header: {
                    Text(exerciseName)
                }

                Section("Plates Per Side") {
                    if breakdown.platesPerSide.isEmpty {
                        Label("Empty bar — no plates needed", systemImage: "checkmark.circle")
                            .foregroundStyle(.white.opacity(0.6))
                            .listRowBackground(LoadoutTheme.surface)
                    } else {
                        ForEach(breakdown.platesPerSide) { plate in
                            HStack {
                                Circle()
                                    .fill(plateColor(for: plate.weight))
                                    .frame(width: 14, height: 14)
                                Text("\(plate.displayWeight) lb")
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(.white)
                                Spacer()
                                Text("× \(plate.countPerSide) per side")
                                    .font(.subheadline.monospacedDigit())
                                    .foregroundStyle(.white.opacity(0.65))
                            }
                            .listRowBackground(LoadoutTheme.surface)
                        }
                        HStack {
                            Text("Per side total")
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.55))
                            Spacer()
                            Text("\(PlateCalculator.formatWeight(max(0, (breakdown.achievedWeight - barWeight) / 2.0))) lb")
                                .font(.subheadline.weight(.bold).monospacedDigit())
                                .foregroundStyle(LoadoutTheme.pulseRed)
                        }
                        .listRowBackground(LoadoutTheme.surface)
                    }
                }

                Section("Warmup Ramp") {
                    ForEach(warmups) { plan in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text(plan.label)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.white)
                                    Text(plan.percentageLabel)
                                        .font(.caption2.weight(.bold))
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(LoadoutTheme.crimson.opacity(0.18), in: Capsule())
                                        .foregroundStyle(LoadoutTheme.pulseRed)
                                }
                                Text(plateSummary(plan.breakdown))
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.55))
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text("\(PlateCalculator.formatWeight(plan.weight)) lb")
                                    .font(.subheadline.weight(.bold).monospacedDigit())
                                    .foregroundStyle(.white)
                                Text("\(plan.reps) reps")
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.55))
                            }
                        }
                        .listRowBackground(LoadoutTheme.surface)
                    }
                }
            }
            .tacticalListStyle()
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Plate Calculator")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        KeyboardHelper.dismiss()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(LoadoutTheme.pulseRed)
                }
            }
        }
    }

    private func plateSummary(_ breakdown: PlateBreakdown) -> String {
        if breakdown.platesPerSide.isEmpty { return "Empty bar" }
        return breakdown.platesPerSide
            .map { "\($0.countPerSide)×\($0.displayWeight)" }
            .joined(separator: " + ") + " / side"
    }

    private func plateColor(for weight: Double) -> Color {
        switch weight {
        case 45: return LoadoutTheme.crimson
        case 35: return LoadoutTheme.neonRose
        case 25: return LoadoutTheme.cyberCyan
        case 10: return .gray
        case 5: return LoadoutTheme.plasmaViolet
        default: return .white
        }
    }
}

private struct BarbellGraphicView: View {
    let platesPerSide: [Double]

    var body: some View {
        GeometryReader { geo in
            let midY = geo.size.height / 2
            ZStack {
                RoundedRectangle(cornerRadius: 4)
                    .fill(LinearGradient(colors: [.gray.opacity(0.5), .white.opacity(0.9), .gray.opacity(0.5)], startPoint: .top, endPoint: .bottom))
                    .frame(height: 12)
                    .padding(.horizontal, 12)

                HStack(spacing: 0) {
                    HStack(spacing: 3) {
                        ForEach(Array(platesPerSide.reversed().enumerated()), id: \.offset) { _, weight in
                            plateRect(weight: weight)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .trailing)

                    HStack {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.white.opacity(0.7))
                            .frame(width: 8, height: 26)
                        Spacer()
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.white.opacity(0.7))
                            .frame(width: 8, height: 26)
                    }
                    .frame(width: min(110, geo.size.width * 0.28))

                    HStack(spacing: 3) {
                        ForEach(Array(platesPerSide.enumerated()), id: \.offset) { _, weight in
                            plateRect(weight: weight)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .position(x: geo.size.width / 2, y: midY)
            }
        }
    }

    private func plateRect(weight: Double) -> some View {
        let height: CGFloat
        let width: CGFloat
        let color: Color

        switch weight {
        case 45:
            height = 92; width = 16; color = LoadoutTheme.crimson
        case 35:
            height = 78; width = 14; color = LoadoutTheme.neonRose
        case 25:
            height = 66; width = 13; color = LoadoutTheme.cyberCyan
        case 10:
            height = 50; width = 10; color = .gray
        case 5:
            height = 40; width = 9; color = LoadoutTheme.plasmaViolet
        default:
            height = 32; width = 8; color = .white
        }

        return RoundedRectangle(cornerRadius: 3, style: .continuous)
            .fill(color.gradient)
            .frame(width: width, height: height)
            .overlay(
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .stroke(.white.opacity(0.32), lineWidth: 0.75)
            )
            .shadow(color: color.opacity(0.45), radius: 3)
    }
}
