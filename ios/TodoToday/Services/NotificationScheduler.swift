import Foundation
import Observation
import UserNotifications

/// Schedules a local notification at the start of each planned task.
/// Unlike the web version, these arrive even when the app is closed.
@MainActor
@Observable
final class NotificationScheduler {
    enum Status {
        case unknown, notDetermined, allowed, denied
    }

    private(set) var status: Status = .unknown

    private let center = UNUserNotificationCenter.current()

    func refreshStatus() async {
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .notDetermined: status = .notDetermined
        case .denied: status = .denied
        default: status = .allowed // authorized, provisional or ephemeral
        }
    }

    func requestPermission() async {
        _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
        await refreshStatus()
    }

    /// Replaces all pending alerts with one per upcoming, unfinished task.
    func sync(tasks: [TodoTask], planned: Bool) {
        center.removeAllPendingNotificationRequests()
        guard planned else { return }

        let nowMinutes = TimeFormat.minutesNow()
        for task in tasks where !task.done && Double(task.start) > nowMinutes {
            guard let date = TimeFormat.dateToday(atMinute: task.start) else { continue }

            let content = UNMutableNotificationContent()
            content.title = "Time to start: \(task.name)"
            content.body = TimeFormat.range(start: task.start, duration: task.duration)
            content.sound = .default

            let when = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: when, repeats: false)
            let request = UNNotificationRequest(identifier: "task-\(task.id.uuidString)", content: content, trigger: trigger)
            center.add(request)
        }
    }

    func clearAll() {
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
    }
}

/// Shows task alerts as banners even while the app is open.
final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationDelegate()

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list, .sound])
    }
}
