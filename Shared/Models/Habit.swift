import Foundation

struct Habit: Identifiable, Codable, Equatable {
    var id: UUID
    var name: String
    var colorHex: String
    var reminderHour: Int?
    var reminderMinute: Int?
    var createdAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        colorHex: String = HabitColorPresets.defaultHex,
        reminderHour: Int? = nil,
        reminderMinute: Int? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.colorHex = colorHex
        self.reminderHour = reminderHour
        self.reminderMinute = reminderMinute
        self.createdAt = createdAt
    }

    var hasReminder: Bool {
        reminderHour != nil && reminderMinute != nil
    }
}

enum HabitColorPresets {
    static let defaultHex = "#33C758"

    static let swatches: [String] = [
        "#33C758",
        "#30D158",
        "#34C759",
        "#00C7BE",
        "#32ADE6",
        "#007AFF",
        "#5856D6",
        "#AF52DE",
        "#FF2D55",
        "#FF9500",
        "#FFCC00",
        "#8E8E93"
    ]
}
