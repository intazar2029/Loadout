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
                            } label: {
                                Image(systemName: "minus")
                                    .font(.title2.weight(.bold))
                                    .frame(width: 52, height: 52)
                                    .background(Color(.secondarySystemFill), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                            .buttonStyle(.plain)

                            VStack(spacing: 2) {
                                Text("\(PlateCalculator.formatWeight(targetWeight)) lb")
                                    .font(.system(size: 36, weight: .bold, design: .rounded))
                                    .monospacedDigit()
                                Text("Total Weight")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity)

                            Button {
                                targetWeight += 5
                            } label: {
                                Image(systemName: "plus")
                                    .font(.title2.weight(.bold))
                                    .frame(width: 52, height: 52)
                                    .background(Color.orange.opacity(0.2), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    .foregroundStyle(.orange)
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
                            .foregroundStyle(.orange)
                        }
                    }
                    .padding(.vertical, 6)
                } header: {
                    Text(exerciseName)
                }

                Section("Plates Per Side") {
                    if breakdown.platesPerSide.isEmpty {
                        Label("Empty bar — no plates needed", systemImage: "checkmark.circle")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(breakdown.platesPerSide) { plate in
                            HStack {
                                Circle()
                                    .fill(plateColor(for: plate.weight))
                                    .frame(width: 14, height: 14)
                                Text("\(plate.displayWeight) lb")
                                    .font(.body.weight(.semibold))
                                Spacer()
                                Text("× \(plate.countPerSide) per side")
                                    .font(.subheadline.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                        }
                        HStack {
                            Text("Per side total")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text("\(PlateCalculator.formatWeight(max(0, (breakdown.achievedWeight - barWeight) / 2.0))) lb")
                                .font(.subheadline.weight(.semibold).monospacedDigit())
                        }
                    }
                }

                Section("Warmup Ramp") {
                    ForEach(warmups) { plan in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text(plan.label)
                                        .font(.subheadline.weight(.semibold))
                                    Text(plan.percentageLabel)
                                        .font(.caption2.weight(.bold))
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.orange.opacity(0.16), in: Capsule())
                                        .foregroundStyle(.orange)
                                }
                                Text(plateSummary(plan.breakdown))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text("\(PlateCalculator.formatWeight(plan.weight)) lb")
                                    .font(.subheadline.weight(.bold).monospacedDigit())
                                Text("\(plan.reps) reps")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Plate Calculator")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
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
        case 45: return .blue
        case 35: return .yellow
        case 25: return .green
        case 10: return .gray
        case 5: return .red
        default: return .purple
        }
    }
}

private struct BarbellGraphicView: View {
    let platesPerSide: [Double]

    var body: some View {
        GeometryReader { geo in
            let midY = geo.size.height / 2
            ZStack {
                // Bar shaft
                RoundedRectangle(cornerRadius: 4)
                    .fill(LinearGradient(colors: [.gray.opacity(0.6), .white.opacity(0.9), .gray.opacity(0.6)], startPoint: .top, endPoint: .bottom))
                    .frame(height: 12)
                    .padding(.horizontal, 12)

                HStack(spacing: 0) {
                    // Left sleeve plates (mirrored)
                    HStack(spacing: 3) {
                        ForEach(Array(platesPerSide.reversed().enumerated()), id: \.offset) { _, weight in
                            plateRect(weight: weight)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .trailing)

                    // Center collar gap
                    HStack {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.secondary)
                            .frame(width: 8, height: 26)
                        Spacer()
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.secondary)
                            .frame(width: 8, height: 26)
                    }
                    .frame(width: min(110, geo.size.width * 0.28))

                    // Right sleeve plates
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
            height = 92; width = 16; color = .blue
        case 35:
            height = 78; width = 14; color = .yellow
        case 25:
            height = 66; width = 13; color = .green
        case 10:
            height = 50; width = 10; color = .gray
        case 5:
            height = 40; width = 9; color = .red
        default:
            height = 32; width = 8; color = .purple
        }

        return RoundedRectangle(cornerRadius: 3, style: .continuous)
            .fill(color.gradient)
            .frame(width: width, height: height)
            .overlay(
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .stroke(.white.opacity(0.28), lineWidth: 0.75)
            )
    }
}
