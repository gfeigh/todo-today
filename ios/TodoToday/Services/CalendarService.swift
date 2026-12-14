import EventKit
import Observation

/// Reads the device's calendars. No login: iOS already syncs the user's accounts.
/// Never writes to them (iOS just has no read-only permission to ask for).
@MainActor
@Observable
final class CalendarService {
    enum Status {
        case unknown, notDetermined, allowed, denied, restricted
    }

    private(set) var status: Status = .unknown
    private(set) var events: [CalendarEvent] = []

    private let store = EKEventStore()

    /// Asks for access. Only called when the user taps "Show calendar".
    func requestAccess() async {
        let granted = await withCheckedContinuation { continuation in
            store.requestFullAccessToEvents { granted, _ in continuation.resume(returning: granted) }
        }
        // A store created before access was granted has to be reset to see the events.
        if granted { store.reset() }
        refresh()
    }

    /// Re-reads permission and the events inside the timeline's window.
    func refresh(now: Date = .now) {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .notDetermined: status = .notDetermined
        case .fullAccess: status = .allowed
        case .restricted: status = .restricted
        default: status = .denied // denied, or write-only, which can't read events
        }
        guard status == .allowed else {
            events = []
            return
        }
        let window = Schedule.Window(now: now)
        let query = store.predicateForEvents(
            withStart: TimeFormat.date(window.lower),
            end: TimeFormat.date(window.upper),
            calendars: nil
        )
        events = store.events(matching: query).filter(Self.isShown).map(Self.calendarEvent)
    }

    /// Refreshes whenever a calendar changes, until the calling task is cancelled.
    func observeChanges() async {
        let changes = NotificationCenter.default.notifications(named: .EKEventStoreChanged).map { _ in () }
        for await _ in changes {
            refresh()
        }
    }

    // MARK: - Private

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
}
