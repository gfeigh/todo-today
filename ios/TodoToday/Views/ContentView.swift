import SwiftUI

/// The single screen: capture on top, plan in the middle, timeline at the bottom.
struct ContentView: View {
    @Environment(DayStore.self) private var store
    @Environment(NotificationScheduler.self) private var notifications
    @Environment(CalendarService.self) private var calendar
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.horizontalSizeClass) private var sizeClass

    @State private var now = Date.now
    @State private var toast: Toast?

    var body: some View {
        VStack(spacing: sizeClass == .regular ? 22 : 16) {
            HeaderView(now: now)
            TaskInputView(now: now)

            ScrollView {
                PlanPanel(now: now)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)

            DayTimelineView(now: now, onPlan: planDay)
        }
        .padding(.horizontal, sizeClass == .regular ? 32 : 16)
        .padding(.top, sizeClass == .regular ? 24 : 8)
        .padding(.bottom, 8)
        .frame(maxWidth: 1100)
        .frame(maxWidth: .infinity)
        .background(Theme.bg.ignoresSafeArea())
        .background(KeyboardDismissOnTap())
        .foregroundStyle(Theme.ink)
        .tint(Theme.purple)
        .overlay(alignment: .top) {
            if let toast {
                ToastView(toast: toast) { self.toast = nil }
                    .padding(.horizontal, 16)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.spring(duration: 0.3), value: toast)
        // A clock that ticks every 15 seconds: moves the "now" line
        // and updates "in 20 min" labels.
        .task {
            await notifications.refreshStatus()
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(15))
                tick()
            }
        }
        .task {
            calendar.refresh()
            await calendar.observeChanges()
        }
        // The timeline rolls forward every 15 minutes, bringing new events into range.
        .onChange(of: Schedule.Window(now: now)) { calendar.refresh(now: now) }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            tick()
            // Expired tasks are only cleared when the app is opened (and at launch, in DayStore).
            store.removeExpired(now: now)
            calendar.refresh(now: now)
            Task { await notifications.refreshStatus() }
        }
    }

    private func tick() {
        now = .now
    }

    private func planDay() {
        guard !store.tasks.isEmpty else {
            show("Add a task first", "Type something above and it lands on the timeline.")
            return
        }
        let wasPlanned = store.planned
        Task {
            if notifications.status == .notDetermined {
                await notifications.requestPermission()
            }
            store.planDay()
            let detail = notifications.status == .allowed
                ? "You’ll get a notification as each task starts."
                : "Turn on notifications in Settings to get a nudge as each task starts."
            show(wasPlanned ? "Plan updated" : "Your day is planned", detail)
        }
    }

    private func show(_ title: String, _ message: String) {
        let next = Toast(title: title, message: message)
        toast = next
        Task {
            try? await Task.sleep(for: .seconds(4))
            if toast?.id == next.id { toast = nil }
        }
    }
}

#Preview {
    let notifications = NotificationScheduler()
    return ContentView()
        .environment(DayStore(notifications: notifications))
        .environment(notifications)
        .environment(CalendarService())
}
