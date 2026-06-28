import Foundation
import UserNotifications

final class NotificationService: ObservableObject {
  @Published private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined

  init() {
    refreshAuthorizationStatus()
  }

  func refreshAuthorizationStatus() {
    UNUserNotificationCenter.current().getNotificationSettings { settings in
      DispatchQueue.main.async {
        self.authorizationStatus = settings.authorizationStatus
      }
    }
  }

  func requestAuthorization() {
    UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in
      self.refreshAuthorizationStatus()
    }
  }

  func syncReminder(for habit: Habit) {
    cancelReminder(for: habit)
    guard habit.hasReminder,
          let hour = habit.reminderHour,
          let minute = habit.reminderMinute else { return }

    requestAuthorizationIfNeeded()

    let content = UNMutableNotificationContent()
    content.title = "Habit reminder"
    content.body = "Time for: \(habit.name)"
    content.sound = .default

    var dateComponents = DateComponents()
    dateComponents.hour = hour
    dateComponents.minute = minute

    let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
    let request = UNNotificationRequest(
      identifier: notificationId(for: habit.id),
      content: content,
      trigger: trigger
    )

    UNUserNotificationCenter.current().add(request)
  }

  func cancelReminder(for habit: Habit) {
    UNUserNotificationCenter.current().removePendingNotificationRequests(
      withIdentifiers: [notificationId(for: habit.id)]
    )
  }

  private func requestAuthorizationIfNeeded() {
    UNUserNotificationCenter.current().getNotificationSettings { settings in
      if settings.authorizationStatus == .notDetermined {
        self.requestAuthorization()
      }
    }
  }

  private func notificationId(for habitId: UUID) -> String {
    "habit-reminder-\(habitId.uuidString)"
  }
}
