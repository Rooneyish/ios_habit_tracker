import Foundation

struct JournalEntry: Identifiable, Codable, Equatable {
    var id: UUID
    var habitId: UUID
    var date: Date
    var note: String

    init(id: UUID = UUID(), habitId: UUID, date: Date, note: String) {
        self.id = id
        self.habitId = habitId
        self.date = date.startOfDay
        self.note = note
    }
}
