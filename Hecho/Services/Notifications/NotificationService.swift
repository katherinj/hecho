import Foundation
import UserNotifications

/// Schedules local reminders for planned experiences.
@MainActor
protocol NotificationService: AnyObject {
    func authorizationStatus() async -> UNAuthorizationStatus
    /// Asks for permission. Call only in response to a user action (e.g. turning on a reminder).
    func requestAuthorization() async -> Bool
    func scheduleReminder(id: UUID, title: String, body: String, at date: Date) async throws
    func cancelReminder(id: UUID)
}

@MainActor
final class LocalNotificationService: NotificationService {
    private let center = UNUserNotificationCenter.current()

    func authorizationStatus() async -> UNAuthorizationStatus {
        await center.notificationSettings().authorizationStatus
    }

    func requestAuthorization() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    func scheduleReminder(id: UUID, title: String, body: String, at date: Date) async throws {
        guard date > .now else { return }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        try await center.add(UNNotificationRequest(identifier: id.uuidString, content: content, trigger: trigger))
    }

    func cancelReminder(id: UUID) {
        center.removePendingNotificationRequests(withIdentifiers: [id.uuidString])
    }
}
