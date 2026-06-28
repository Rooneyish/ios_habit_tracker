import WidgetKit
import SwiftUI

struct HabitEntry: TimelineEntry {
    let date: Date
    let habits: [HabitSnapshot]
    let completedCount: Int
}

struct HabitSnapshot: Identifiable {
    let id: UUID
    let name: String
    let colorHex: String
    let isCompletedToday: Bool
}

struct HabitProvider: TimelineProvider {
    func placeholder(in context: Context) -> HabitEntry {
        sampleEntry
    }

    func getSnapshot(in context: Context, completion: @escaping (HabitEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<HabitEntry>) -> Void) {
        let entry = loadEntry()
        let nextMidnight = Calendar.current.startOfDay(for: Date().addingDays(1))
        let timeline = Timeline(entries: [entry], policy: .after(nextMidnight))
        completion(timeline)
    }

    private func loadEntry() -> HabitEntry {
        let store = HabitStore()
        let snapshots = store.habits.map { habit in
            HabitSnapshot(
                id: habit.id,
                name: habit.name,
                colorHex: habit.colorHex,
                isCompletedToday: store.isCompletedToday(habitId: habit.id)
            )
        }
        return HabitEntry(
            date: Date(),
            habits: snapshots,
            completedCount: store.todayCompletedCount()
        )
    }

    private var sampleEntry: HabitEntry {
        HabitEntry(
            date: Date(),
            habits: [
                HabitSnapshot(id: UUID(), name: "Study", colorHex: "#33C758", isCompletedToday: true),
                HabitSnapshot(id: UUID(), name: "Exercise", colorHex: "#007AFF", isCompletedToday: false)
            ],
            completedCount: 1
        )
    }
}

struct HabitTrackerWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    var entry: HabitProvider.Entry

    var body: some View {
        switch family {
        case .systemMedium:
            mediumView
        default:
            smallView
        }
    }

    private var smallView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Habit Tracker")
                .font(.caption)
                .foregroundColor(.secondary)
            Spacer()
            Text("\(entry.completedCount)/\(entry.habits.count)")
                .font(.title.weight(.bold))
            Text("done today")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding()
    }

    private var mediumView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Today")
                    .font(.headline)
                Spacer()
                Text("\(entry.completedCount)/\(entry.habits.count)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            if entry.habits.isEmpty {
                Text("No habits yet")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else {
                ForEach(entry.habits.prefix(4)) { habit in
                    HStack(spacing: 8) {
                        Circle()
                            .fill(Color(hex: habit.colorHex))
                            .frame(width: 8, height: 8)
                        Text(habit.name)
                            .font(.subheadline)
                            .lineLimit(1)
                        Spacer()
                        Image(systemName: habit.isCompletedToday ? "checkmark.circle.fill" : "circle")
                            .foregroundColor(habit.isCompletedToday ? Color(hex: habit.colorHex) : .secondary)
                    }
                }
            }
        }
        .padding()
    }
}

struct HabitTrackerWidget: Widget {
    let kind: String = "HabitTrackerWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: HabitProvider()) { entry in
            HabitTrackerWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Habit Tracker")
        .description("See today's habit progress.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
