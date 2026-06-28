import Foundation
#if canImport(WidgetKit)
import WidgetKit
#endif

struct HabitData: Codable {
    var habits: [Habit]
    var completions: [HabitCompletion]
    var journalEntries: [JournalEntry]

    static let empty = HabitData(habits: [], completions: [], journalEntries: [])
}

enum HabitStoreError: Error {
    case containerUnavailable
}

final class HabitStore: ObservableObject {
    static let appGroupID = "group.com.habittracker.app"
    private static let dataFileName = "habits.json"
    private static let weekStartsOnSundayKey = "weekStartsOnSunday"

    @Published private(set) var habits: [Habit] = []
    @Published private(set) var completions: [HabitCompletion] = []
    @Published private(set) var journalEntries: [JournalEntry] = []
    @Published var weekStartsOnSunday: Bool {
        didSet {
            sharedDefaults?.set(weekStartsOnSunday, forKey: Self.weekStartsOnSundayKey)
        }
    }

    private let fileManager = FileManager.default
    private var sharedDefaults: UserDefaults? {
        UserDefaults(suiteName: Self.appGroupID)
    }

    init(loadImmediately: Bool = true) {
        weekStartsOnSunday = sharedDefaults?.object(forKey: Self.weekStartsOnSundayKey) as? Bool ?? true
        if loadImmediately {
            load()
        }
    }

    // MARK: - Persistence

    func load() {
        guard let url = dataFileURL else { return }
        guard fileManager.fileExists(atPath: url.path) else {
            habits = []
            completions = []
            journalEntries = []
            return
        }
        do {
            let data = try Data(contentsOf: url)
            let decoded = try JSONDecoder().decode(HabitData.self, from: data)
            habits = decoded.habits
            completions = decoded.completions
            journalEntries = decoded.journalEntries
        } catch {
            habits = []
            completions = []
            journalEntries = []
        }
    }

    func save() {
        guard let url = dataFileURL else { return }
        let payload = HabitData(habits: habits, completions: completions, journalEntries: journalEntries)
        do {
            let data = try JSONEncoder().encode(payload)
            let directory = url.deletingLastPathComponent()
            if !fileManager.fileExists(atPath: directory.path) {
                try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
            }
            try data.write(to: url, options: .atomic)
            notifyWidgetReload()
        } catch {
            // Personal app — silent fail on write errors
        }
    }

    private var dataFileURL: URL? {
        fileManager.containerURL(forSecurityApplicationGroupIdentifier: Self.appGroupID)?
            .appendingPathComponent(Self.dataFileName)
    }

    private func notifyWidgetReload() {
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }

    // MARK: - Habits CRUD

    func addHabit(_ habit: Habit) {
        habits.append(habit)
        save()
    }

    func updateHabit(_ habit: Habit) {
        guard let index = habits.firstIndex(where: { $0.id == habit.id }) else { return }
        habits[index] = habit
        save()
    }

    func deleteHabit(_ habit: Habit) {
        habits.removeAll { $0.id == habit.id }
        completions.removeAll { $0.habitId == habit.id }
        journalEntries.removeAll { $0.habitId == habit.id }
        save()
    }

    func habit(for id: UUID) -> Habit? {
        habits.first { $0.id == id }
    }

    // MARK: - Completions

    func isCompleted(habitId: UUID, on date: Date) -> Bool {
        let day = date.startOfDay
        return completions.contains { $0.habitId == habitId && $0.date.isSameDay(as: day) }
    }

    func isCompletedToday(habitId: UUID) -> Bool {
        isCompleted(habitId: habitId, on: Date())
    }

    func toggleCompletion(habitId: UUID, on date: Date) {
        let day = date.startOfDay
        if let index = completions.firstIndex(where: { $0.habitId == habitId && $0.date.isSameDay(as: day) }) {
            completions.remove(at: index)
        } else {
            guard day <= Date().startOfDay else { return }
            completions.append(HabitCompletion(habitId: habitId, date: day))
        }
        save()
    }

    func toggleToday(habitId: UUID) {
        toggleCompletion(habitId: habitId, on: Date())
    }

    func completionDates(for habitId: UUID) -> [Date] {
        completions
            .filter { $0.habitId == habitId }
            .map { $0.date.startOfDay }
            .sorted()
    }

    // MARK: - Journal

    func journalEntry(habitId: UUID, on date: Date) -> JournalEntry? {
        let day = date.startOfDay
        return journalEntries.first { $0.habitId == habitId && $0.date.isSameDay(as: day) }
    }

    func hasJournal(habitId: UUID, on date: Date) -> Bool {
        journalEntry(habitId: habitId, on: date) != nil
    }

    func setJournal(habitId: UUID, on date: Date, note: String) {
        let day = date.startOfDay
        let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        if let index = journalEntries.firstIndex(where: { $0.habitId == habitId && $0.date.isSameDay(as: day) }) {
            if trimmed.isEmpty {
                journalEntries.remove(at: index)
            } else {
                journalEntries[index].note = trimmed
            }
        } else if !trimmed.isEmpty {
            journalEntries.append(JournalEntry(habitId: habitId, date: day, note: trimmed))
        }
        save()
    }

    func deleteJournal(habitId: UUID, on date: Date) {
        setJournal(habitId: habitId, on: date, note: "")
    }

    // MARK: - Streaks

    func currentStreak(for habitId: UUID) -> Int {
        streakEndingAt(habitId: habitId, endDate: Date().startOfDay)
    }

    func longestStreak(for habitId: UUID) -> Int {
        let dates = completionDates(for: habitId)
        guard !dates.isEmpty else { return 0 }

        var longest = 1
        var current = 1
        for index in 1..<dates.count {
            let gap = Date.daysBetween(dates[index - 1], and: dates[index])
            if gap == 1 {
                current += 1
                longest = max(longest, current)
            } else if gap > 1 {
                current = 1
            }
        }
        return longest
    }

    private func streakEndingAt(habitId: UUID, endDate: Date) -> Int {
        var streak = 0
        var cursor = endDate.startOfDay

        if !isCompleted(habitId: habitId, on: cursor) {
            cursor = cursor.addingDays(-1)
        }

        while isCompleted(habitId: habitId, on: cursor) {
            streak += 1
            cursor = cursor.addingDays(-1)
        }
        return streak
    }

    // MARK: - Stats

    func completionsCount(for habitId: UUID, from start: Date, to end: Date) -> Int {
        let startDay = start.startOfDay
        let endDay = end.startOfDay
        return completions.filter { completion in
            completion.habitId == habitId &&
                completion.date.startOfDay >= startDay &&
                completion.date.startOfDay <= endDay
        }.count
    }

    func completionRate(for habitId: UUID, from start: Date, to end: Date) -> Double {
        let startDay = start.startOfDay
        let endDay = min(end.startOfDay, Date().startOfDay)
        guard startDay <= endDay else { return 0 }

        let totalDays = Date.daysBetween(startDay, and: endDay) + 1
        let done = completionsCount(for: habitId, from: startDay, to: endDay)
        return totalDays > 0 ? Double(done) / Double(totalDays) : 0
    }

    func todayCompletedCount() -> Int {
        habits.filter { isCompletedToday(habitId: $0.id) }.count
    }

    func startOfWeek(containing date: Date = Date()) -> Date {
        let day = date.startOfDay
        let weekdayIndex = Calendar.current.weekdayIndex(for: day, weekStartsOnSunday: weekStartsOnSunday)
        return day.addingDays(-weekdayIndex)
    }

    func startOfMonth(containing date: Date = Date()) -> Date {
        let components = Calendar.current.dateComponents([.year, .month], from: date)
        return Calendar.current.date(from: components)?.startOfDay ?? date.startOfDay
    }
}
