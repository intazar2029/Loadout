import Foundation

struct PlateCount: Identifiable, Equatable {
    let weight: Double
    let countPerSide: Int

    var id: Double { weight }

    var displayWeight: String {
        if weight.truncatingRemainder(dividingBy: 1) == 0 {
            return "\(Int(weight))"
        }
        return String(format: "%.1f", weight)
    }
}

struct PlateBreakdown: Equatable {
    let targetWeight: Double
    let barWeight: Double
    let platesPerSide: [PlateCount]
    let achievedWeight: Double
    let remainderPerSide: Double

    var weightPerSide: Double {
        max(0, (targetWeight - barWeight) / 2.0)
    }

    var flatPlatesPerSide: [Double] {
        platesPerSide.flatMap { Array(repeating: $0.weight, count: $0.countPerSide) }
    }
}

struct WarmupSetPlan: Identifiable, Equatable {
    let id = UUID()
    let label: String
    let percentageLabel: String
    let weight: Double
    let reps: Int
    let breakdown: PlateBreakdown
}

enum PlateCalculator {
    static let standardBarWeight: Double = 45.0
    static let standardPlates: [Double] = [45, 35, 25, 10, 5, 2.5]

    static func calculate(
        targetWeight: Double,
        barWeight: Double = standardBarWeight,
        availablePlates: [Double] = standardPlates
    ) -> PlateBreakdown {
        guard targetWeight > barWeight else {
            return PlateBreakdown(
                targetWeight: targetWeight,
                barWeight: barWeight,
                platesPerSide: [],
                achievedWeight: barWeight,
                remainderPerSide: 0
            )
        }

        let sortedPlates = availablePlates.sorted(by: >)
        var remaining = (targetWeight - barWeight) / 2.0
        var counts: [PlateCount] = []

        for plate in sortedPlates {
            guard plate > 0 else { continue }
            let count = Int((remaining + 0.0001) / plate)
            if count > 0 {
                counts.append(PlateCount(weight: plate, countPerSide: count))
                remaining -= Double(count) * plate
            }
        }

        let sideTotal = counts.reduce(0.0) { $0 + ($1.weight * Double($1.countPerSide)) }
        let achieved = barWeight + sideTotal * 2.0
        let roundedRemainder = max(0, (remaining * 100).rounded() / 100)

        return PlateBreakdown(
            targetWeight: targetWeight,
            barWeight: barWeight,
            platesPerSide: counts,
            achievedWeight: achieved,
            remainderPerSide: roundedRemainder
        )
    }

    static func roundToNearestFive(_ weight: Double, minimum: Double = standardBarWeight) -> Double {
        let rounded = (weight / 5.0).rounded() * 5.0
        return max(minimum, rounded)
    }

    static func warmupSets(
        workingWeight: Double,
        barWeight: Double = standardBarWeight
    ) -> [WarmupSetPlan] {
        guard workingWeight > barWeight else {
            return [
                WarmupSetPlan(
                    label: "Warmup 1",
                    percentageLabel: "Bar",
                    weight: barWeight,
                    reps: 10,
                    breakdown: calculate(targetWeight: barWeight, barWeight: barWeight)
                )
            ]
        }

        let ramp: [(label: String, pctLabel: String, fraction: Double, reps: Int)] = [
            ("Warmup 1", "Bar", 0.0, 10),
            ("Warmup 2", "50%", 0.50, 5),
            ("Warmup 3", "70%", 0.70, 3),
            ("Warmup 4", "85%", 0.85, 2)
        ]

        var plans: [WarmupSetPlan] = []
        var lastWeight: Double = -1

        for step in ramp {
            let computed = step.fraction == 0 ? barWeight : roundToNearestFive(workingWeight * step.fraction, minimum: barWeight)
            if computed >= workingWeight && step.fraction > 0 { continue }
            if computed == lastWeight && step.fraction > 0 { continue }
            lastWeight = computed
            plans.append(
                WarmupSetPlan(
                    label: step.label,
                    percentageLabel: step.pctLabel,
                    weight: computed,
                    reps: step.reps,
                    breakdown: calculate(targetWeight: computed, barWeight: barWeight)
                )
            )
        }

        return plans
    }

    static func formatWeight(_ value: Double) -> String {
        if value.truncatingRemainder(dividingBy: 1) == 0 {
            return "\(Int(value))"
        }
        return String(format: "%.1f", value)
    }
}
