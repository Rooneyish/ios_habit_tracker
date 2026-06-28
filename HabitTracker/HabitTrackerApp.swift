import SwiftUI

@main
struct HabitTrackerApp: App {
    @StateObject private var store = HabitStore()
    @StateObject private var notificationService = NotificationService()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environmentObject(notificationService)
                .onAppear {
                    store.habits.forEach { notificationService.syncReminder(for: $0) }
                }
        }
    }
}
