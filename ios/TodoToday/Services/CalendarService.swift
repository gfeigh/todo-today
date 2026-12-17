import EventKit
import Observation

/// Reads the device's calendars and reminders. No login: iOS already syncs the user's accounts.
/// Never writes to them (iOS just has no read-only permission to ask for).
@MainActor
@Observable
final class CalendarService {
    enum Status {
        case unknown, notDetermined, allowed, denied, restricted
    }

    /// How long a reminder is drawn for, since reminders only have a due time.
    nonisolated static let reminderDuration = 30

    /// Access to calendar events.
    private(set) var status: Status = .unknown
    /// Access to reminders, asked for separately by iOS.
    private(set) var reminderStatus: Status = .unknown
    private(set) var events: [CalendarEvent] = []
    private(set) var reminders: [CalendarEvent] = []

    /// Everything to draw on the timeline.
    var timelineItems: [CalendarEvent] { events + reminders }

    private let store = EKEventStore()
    /// Reminders are fetched asynchronously; only the latest fetch is kept.
    private var reminderFetch: Task<Void, Never>?

    /// Asks for whichever access hasn't been asked for yet. Only called when the user taps the chip.
    func requestAccess() async {
        var granted = false
        if EKEventStore.authorizationStatus(for: .event) == .notDetermined {
            granted = await withCheckedContinuation { continuation in
                store.requestFullAccessToEvents { granted, _ in continuation.resume(returning: granted) }
            } || granted
        }
        if EKEventStore.authorizationStatus(for: .reminder) == .notDetermined {
            granted = await withCheckedContinuation { continuation in
                store.requestFullAccessToReminders { granted, _ in continuation.resume(returning: granted) }
            } || granted
        }
        // A store created before access was granted has to be reset to see the items.
        if granted { store.reset() }
        refresh()
    }

    /// Re-reads permission and the events and reminders inside the timeline's window.
    func refresh(now: Date = .now) {
        status = Self.status(for: .event)
        reminderStatus = Self.status(for: .reminder)
        let window = Schedule.Window(now: now)

        if status == .allowed {
            let query = store.predicateForEvents(
                withStart: TimeFormat.date(window.lower),
                end: TimeFormat.date(window.upper),
                calendars: nil
            )
            events = store.events(matching: query).filter(Self.isShown).map(Self.calendarEvent)
        } else {
            events = []
        }

        reminderFetch?.cancel()
        guard reminderStatus == .allowed else {
            reminders = []
            return
        }
        let query = store.predicateForIncompleteReminders(
            // Starts earlier so a reminder due just before the window still shows its tail.
            withDueDateStarting: TimeFormat.date(window.lower - Self.reminderDuration),
            ending: TimeFormat.date(window.upper),
            calendars: nil
        )
        reminderFetch = Task { [store] in
            let fetched = await withCheckedContinuation { continuation in
                store.fetchReminders(matching: query) { reminders in
                    continuation.resume(returning: (reminders ?? []).compactMap(Self.reminderItem))
                }
            }
            guard !Task.isCancelled else { return }
            reminders = fetched
        }
    }

    /// Refreshes whenever a calendar or reminder list changes, until the calling task is cancelled.
    func observeChanges() async {
        let changes = NotificationCenter.default.notifications(named: .EKEventStoreChanged).map { _ in () }
        for await _ in changes {
            refresh()
        }
    }

    // MARK: - Private

    private static func status(for type: EKEntityType) -> Status {
        switch EKEventStore.authorizationStatus(for: type) {
        case .notDetermined: .notDetermined
        case .fullAccess: .allowed
        case .restricted: .restricted
        default: .denied // denied, or write-only, which can't read
        }
    }

    /// All-day events would shade the whole timeline; canceled and declined ones aren't happening.
    private static func isShown(_ event: EKEvent) -> Bool {
        guard !event.isAllDay, event.status != .canceled else { return false }
        let declined = event.attendees?.contains { $0.isCurrentUser && $0.participantStatus == .declined } ?? false
        return !declined
    }

    private static func calendarEvent(_ event: EKEvent) -> CalendarEvent {
        let start = TimeFormat.minutesNow(event.startDate)
        let end = TimeFormat.minutesNow(event.endDate)
        let title = event.title ?? ""
        return CalendarEvent(
            // Occurrences of a repeating event share an identifier, so add the start.
            id: "\(event.calendarItemIdentifier)-\(event.startDate.timeIntervalSince1970)",
            title: title.isEmpty ? "Busy" : title,
            start: Int(start.rounded(.down)),
            end: Int(end.rounded(.up))
        )
    }

    /// A reminder with a due time, drawn as a block of `reminderDuration` minutes.
    /// Reminders due on a day but not at a time are left out, like all-day events.
    /// Runs on EventKit's queue, so it can't touch the service.
    nonisolated private static func reminderItem(_ reminder: EKReminder) -> CalendarEvent? {
        guard let components = reminder.dueDateComponents, components.hour != nil,
              let due = Calendar.current.date(from: components)
        else { return nil }
        let start = Int(TimeFormat.minutesNow(due).rounded(.down))
        let title = reminder.title ?? ""
        return CalendarEvent(
            id: "reminder-\(reminder.calendarItemIdentifier)-\(due.timeIntervalSince1970)",
            title: title.isEmpty ? "Reminder" : title,
            start: start,
            end: start + reminderDuration,
            kind: .reminder
        )
    }
}
