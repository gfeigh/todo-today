import SwiftUI
import UserNotifications

@main
struct TodoTodayApp: App {
    @State private var notifications: NotificationScheduler
    @State private var store: DayStore
    @State private var calendar = CalendarService()

    init() {
        UNUserNotificationCenter.current().delegate = NotificationDelegate.shared
        let notifications = NotificationScheduler()
        _notifications = State(initialValue: notifications)
        _store = State(initialValue: DayStore(notifications: notifications))
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
                .environment(notifications)
                .environment(calendar)
        }
    }
}
