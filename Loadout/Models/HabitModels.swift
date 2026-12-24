import Foundation
import SwiftData

@Model
public final class HabitItem {
    public var id: UUID = UUID()
    public var title: String = ""
    public var iconName: String = "checkmark.circle.fill"
    public var colorName: String = "orange"
    public var orderIndex: Int = 0
    public var completionDates: [Date] = []
    public var createdAt: Date = Date.now

    public init(
        id: UUID = UUID(),
        title: String,
        iconName: String = "checkmark.circle.fill",
        colorName: String = "orange",
        orderIndex: Int = 0,
        completionDates: [Date] = [],
        createdAt: Date = .now
    ) {
        self.id = id
        self.title = title
        self.iconName = iconName
        self.colorName = colorName
        self.orderIndex = orderIndex
        self.completionDates = completionDates
        self.createdAt = createdAt
    }

    public func isCompleted(on date: Date, calendar: Calendar = .current) -> Bool {
        completionDates.contains { calendar.isDate($0, inSameDayAs: date) }
    }

    public func toggle(on date: Date = .now, calendar: Calendar = .current) {
        if isCompleted(on: date, calendar: calendar) {
            completionDates.removeAll { calendar.isDate($0, inSameDayAs: date) }
        } else {
            completionDates.append(calendar.startOfDay(for: date))
        }
    }

    public var currentStreak: Int {
        let calendar = Calendar.current
        let uniqueDays = Set(completionDates.map { calendar.startOfDay(for: $0) })
        let today = calendar.startOfDay(for: Date.now)
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: today) else {
            return uniqueDays.contains(today) ? 1 : 0
        }

        var checkDay = uniqueDays.contains(today) ? today : yesterday
        guard uniqueDays.contains(checkDay) else { return 0 }

        var streak = 0
        while uniqueDays.contains(checkDay) {
            streak += 1
            guard let prev = calendar.date(byAdding: .day, value: -1, to: checkDay) else { break }
            checkDay = prev
        }
        return streak
    }
}
