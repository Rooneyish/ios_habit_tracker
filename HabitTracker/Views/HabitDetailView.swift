import SwiftUI

struct HabitDetailView: View {
    @EnvironmentObject private var store: HabitStore

    let habit: Habit

    @State private var showingEdit = false
    @State private var journalDate: Date?
    @State private var showingJournal = false

    private var currentHabit: Habit {
        store.habit(for: habit.id) ?? habit
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                statsRow

                VStack(alignment: .leading, spacing: 8) {
                    Text("Heatmap")
                        .font(.headline)
                    Text("Tap a day to toggle. Long-press to journal.")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    HeatmapView(habit: currentHabit) { date in
                        store.toggleCompletion(habitId: currentHabit.id, on: date)
                    } onCellLongPressed: { date in
                        journalDate = date
                        showingJournal = true
                    }
                }

                legend
            }
            .padding()
        }
        .navigationTitle(currentHabit.name)
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Edit") {
                    showingEdit = true
                }
            }
        }
        .sheet(isPresented: $showingEdit) {
            AddEditHabitView(habit: currentHabit)
        }
        .sheet(isPresented: $showingJournal) {
            if let journalDate {
                JournalSheet(habit: currentHabit, date: journalDate)
            }
        }
    }

    private var statsRow: some View {
        HStack(spacing: 12) {
            statCard(title: "Current", value: "\(store.currentStreak(for: currentHabit.id))", subtitle: "day streak")
            statCard(title: "Longest", value: "\(store.longestStreak(for: currentHabit.id))", subtitle: "days")
            let rate = store.completionRate(
                for: currentHabit.id,
                from: store.startOfMonth(),
                to: Date()
            )
            statCard(title: "This month", value: "\(Int(rate * 100))%", subtitle: "completion")
        }
    }

    private func statCard(title: String, value: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            Text(value)
                .font(.title2.weight(.bold))
            Text(subtitle)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color.secondary.opacity(0.1))
        .cornerRadius(12)
    }

    private var legend: some View {
        HStack(spacing: 16) {
            legendItem(color: Color(hex: currentHabit.colorHex), label: "Done")
            legendItem(color: Color.secondary.opacity(0.2), label: "Missed")
            HStack(spacing: 4) {
                RoundedRectangle(cornerRadius: 2)
                    .strokeBorder(Color.primary.opacity(0.5), lineWidth: 1)
                    .frame(width: 12, height: 12)
                Text("Journal")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }

    private func legendItem(color: Color, label: String) -> some View {
        HStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 2)
                .fill(color)
                .frame(width: 12, height: 12)
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}
