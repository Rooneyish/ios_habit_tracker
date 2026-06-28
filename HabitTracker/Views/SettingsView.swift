import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: HabitStore
    @EnvironmentObject private var notificationService: NotificationService

    var body: some View {
        NavigationView {
            Form {
                Section("Calendar") {
                    Toggle("Week starts on Sunday", isOn: $store.weekStartsOnSunday)
                }

                Section("Notifications") {
                    Button("Request notification permission") {
                        notificationService.requestAuthorization()
                    }
                    Text("Enable reminders when creating or editing a habit.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Section("About") {
                    Text("Inspired by Life of Discipline — GitHub-style habit heatmaps.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("Settings")
        }
        .navigationViewStyle(.stack)
    }
}
