import SwiftUI

struct JournalSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: HabitStore

    let habit: Habit
    let date: Date

    @State private var note: String

    init(habit: Habit, date: Date) {
        self.habit = habit
        self.date = date
        _note = State(initialValue: "")
    }

    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 16) {
                Text(formattedDate)
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                TextEditor(text: $note)
                    .frame(minHeight: 160)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.secondary.opacity(0.3), lineWidth: 1)
                    )

                if !store.isCompleted(habitId: habit.id, on: date) {
                    Text("Tip: Mark this day complete from the heatmap, then add a reflection.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()
            }
            .padding()
            .navigationTitle("Journal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        store.setJournal(habitId: habit.id, on: date, note: note)
                        dismiss()
                    }
                }
            }
            .onAppear {
                note = store.journalEntry(habitId: habit.id, on: date)?.note ?? ""
            }
        }
    }

    private var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }
}
