import SwiftUI

struct AddEditHabitView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: HabitStore
    @EnvironmentObject private var notificationService: NotificationService

    let editingHabit: Habit?

    @State private var name: String
    @State private var selectedColorHex: String
    @State private var reminderEnabled: Bool
    @State private var reminderTime: Date

    init(habit: Habit? = nil) {
        editingHabit = habit
        _name = State(initialValue: habit?.name ?? "")
        _selectedColorHex = State(initialValue: habit?.colorHex ?? HabitColorPresets.defaultHex)
        let hasReminder = habit?.hasReminder ?? false
        _reminderEnabled = State(initialValue: hasReminder)
        if let hour = habit?.reminderHour, let minute = habit?.reminderMinute {
            var components = DateComponents()
            components.hour = hour
            components.minute = minute
            let date = Calendar.current.date(from: components) ?? Date()
            _reminderTime = State(initialValue: date)
        } else {
            var components = DateComponents()
            components.hour = 9
            components.minute = 0
            _reminderTime = State(initialValue: Calendar.current.date(from: components) ?? Date())
        }
    }

    var body: some View {
        NavigationView {
            Form {
                Section("Name") {
                    TextField("Habit name", text: $name)
                }

                Section("Color") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 12) {
                        ForEach(HabitColorPresets.swatches, id: \.self) { hex in
                            Circle()
                                .fill(Color(hex: hex))
                                .frame(width: 32, height: 32)
                                .overlay(
                                    Circle()
                                        .strokeBorder(Color.primary, lineWidth: selectedColorHex == hex ? 2 : 0)
                                )
                                .onTapGesture {
                                    selectedColorHex = hex
                                }
                        }
                    }
                    .padding(.vertical, 8)
                }

                Section("Reminder") {
                    Toggle("Daily reminder", isOn: $reminderEnabled)
                    if reminderEnabled {
                        DatePicker("Time", selection: $reminderTime, displayedComponents: .hourAndMinute)
                    }
                }
            }
            .navigationTitle(editingHabit == nil ? "New Habit" : "Edit Habit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }

        let components = Calendar.current.dateComponents([.hour, .minute], from: reminderTime)
        let hour = reminderEnabled ? components.hour : nil
        let minute = reminderEnabled ? components.minute : nil

        if var existing = editingHabit {
            existing.name = trimmedName
            existing.colorHex = selectedColorHex
            existing.reminderHour = hour
            existing.reminderMinute = minute
            store.updateHabit(existing)
            notificationService.syncReminder(for: existing)
        } else {
            let habit = Habit(
                name: trimmedName,
                colorHex: selectedColorHex,
                reminderHour: hour,
                reminderMinute: minute
            )
            store.addHabit(habit)
            notificationService.syncReminder(for: habit)
        }
        dismiss()
    }
}
