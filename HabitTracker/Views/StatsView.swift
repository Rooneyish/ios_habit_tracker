import SwiftUI

struct StatsView: View {
    @EnvironmentObject private var store: HabitStore

    var body: some View {
        NavigationView {
            Group {
                if store.habits.isEmpty {
                    Text("Add habits to see stats.")
                        .foregroundColor(.secondary)
                } else {
                    statsContent
                }
            }
            .navigationTitle("Stats")
        }
        .navigationViewStyle(.stack)
    }

    private var statsContent: some View {
        List {
            Section("This week") {
                let weekStart = store.startOfWeek()
                let weekEnd = Date().startOfDay
                let totalCompletions = store.habits.reduce(0) { sum, habit in
                    sum + store.completionsCount(for: habit.id, from: weekStart, to: weekEnd)
                }
                HStack {
                    Text("Total completions")
                    Spacer()
                    Text("\(totalCompletions)")
                        .foregroundColor(.secondary)
                }
            }

            Section("This month") {
                let monthStart = store.startOfMonth()
                let monthEnd = Date().startOfDay
                ForEach(rankedHabits(from: monthStart, to: monthEnd)) { item in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Circle()
                                .fill(Color(hex: item.habit.colorHex))
                                .frame(width: 10, height: 10)
                            Text(item.habit.name)
                            Spacer()
                            Text("\(Int(item.rate * 100))%")
                                .foregroundColor(.secondary)
                        }
                        HeatmapView(habit: item.habit, compact: true)
                            .allowsHitTesting(false)
                    }
                    .padding(.vertical, 4)
                }
            }

            Section("Streaks") {
                ForEach(store.habits) { habit in
                    HStack {
                        Text(habit.name)
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("Current: \(store.currentStreak(for: habit.id))")
                            Text("Best: \(store.longestStreak(for: habit.id))")
                        }
                        .font(.caption)
                        .foregroundColor(.secondary)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    private struct RankedHabit: Identifiable {
        let habit: Habit
        let rate: Double
        var id: UUID { habit.id }
    }

    private func rankedHabits(from start: Date, to end: Date) -> [RankedHabit] {
        store.habits
            .map { habit in
                RankedHabit(
                    habit: habit,
                    rate: store.completionRate(for: habit.id, from: start, to: end)
                )
            }
            .sorted { $0.rate > $1.rate }
    }
}
