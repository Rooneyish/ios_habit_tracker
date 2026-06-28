import Foundation

struct HabitCompletion: Codable, Equatable, Hashable {
    var habitId: UUID
    var date: Date

    init(habitId: UUID, date: Date) {
        self.habitId = habitId
        self.date = date.startOfDay
    }
}
