import SwiftUI

struct HabitListView: View {
    @EnvironmentObject private var store: HabitStore
    @EnvironmentObject private var notificationService: NotificationService
    @State private var showingAddHabit = false

    var body: some View {
        NavigationView {
            Group {
                if store.habits.isEmpty {
                    emptyState
                } else {
                    habitList
                }
            }
            .navigationTitle("Today")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingAddHabit = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddHabit) {
                AddEditHabitView()
            }
        }
        .navigationViewStyle(.stack)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "square.grid.3x3.fill")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            Text("No habits yet")
                .font(.title2.weight(.semibold))
            Text("Add a habit to start tracking with your heatmap.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            Button("Add Habit") {
                showingAddHabit = true
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
    }

    private var habitList: some View {
        List {
            Section {
                let done = store.todayCompletedCount()
                let total = store.habits.count
                HStack {
                    Text("\(done) of \(total) done today")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                    if total > 0 {
                        Text("\(Int((Double(done) / Double(total)) * 100))%")
                            .font(.subheadline.weight(.medium))
                            .foregroundColor(.accentColor)
                    }
                }
            }

            Section("Habits") {
                ForEach(store.habits) { habit in
                    HStack(spacing: 0) {
                        NavigationLink(destination: HabitDetailView(habit: habit)) {
                            HabitRowLabel(habit: habit)
                        }
                        Button {
                            store.toggleToday(habitId: habit.id)
                        } label: {
                            Image(systemName: store.isCompletedToday(habitId: habit.id) ? "checkmark.circle.fill" : "circle")
                                .font(.title2)
                                .foregroundColor(store.isCompletedToday(habitId: habit.id) ? Color(hex: habit.colorHex) : .secondary)
                                .frame(width: 44, height: 44)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .onDelete(perform: deleteHabits)
            }
        }
        .listStyle(.insetGrouped)
    }

    private func deleteHabits(at offsets: IndexSet) {
        for index in offsets {
            let habit = store.habits[index]
            notificationService.cancelReminder(for: habit)
            store.deleteHabit(habit)
        }
    }
}

struct HabitRowLabel: View {
    @EnvironmentObject private var store: HabitStore
    let habit: Habit

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(Color(hex: habit.colorHex))
                .frame(width: 12, height: 12)

            VStack(alignment: .leading, spacing: 2) {
                Text(habit.name)
                    .font(.body)
                    .foregroundColor(.primary)
                let streak = store.currentStreak(for: habit.id)
                if streak > 0 {
                    Text("\(streak) day streak")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }
}
