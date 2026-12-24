import Foundation
import SwiftData

@Model
public final class MacroLogEntry {
    public var id: UUID = UUID()
    public var name: String = ""
    public var calories: Int = 0
    public var protein: Double = 0
    public var carbs: Double = 0
    public var fats: Double = 0
    public var loggedAt: Date = Date.now

    public init(
        id: UUID = UUID(),
        name: String,
        calories: Int,
        protein: Double,
        carbs: Double = 0,
        fats: Double = 0,
        loggedAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.calories = calories
        self.protein = protein
        self.carbs = carbs
        self.fats = fats
        self.loggedAt = loggedAt
    }
}

@Model
public final class SavedMeal {
    public var id: UUID = UUID()
    public var name: String = ""
    public var calories: Int = 0
    public var protein: Double = 0
    public var carbs: Double = 0
    public var fats: Double = 0
    public var isFavorite: Bool = false
    public var createdAt: Date = Date.now

    public init(
        id: UUID = UUID(),
        name: String,
        calories: Int,
        protein: Double,
        carbs: Double = 0,
        fats: Double = 0,
        isFavorite: Bool = false,
        createdAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.calories = calories
        self.protein = protein
        self.carbs = carbs
        self.fats = fats
        self.isFavorite = isFavorite
        self.createdAt = createdAt
    }
}

@Model
public final class DailyTargets {
    public var id: UUID = UUID()
    public var calories: Int = 2400
    public var protein: Double = 180
    public var carbs: Double = 240
    public var fats: Double = 70
    public var updatedAt: Date = Date.now

    public init(
        id: UUID = UUID(),
        calories: Int = 2400,
        protein: Double = 180,
        carbs: Double = 240,
        fats: Double = 70,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.calories = calories
        self.protein = protein
        self.carbs = carbs
        self.fats = fats
        self.updatedAt = updatedAt
    }
}
