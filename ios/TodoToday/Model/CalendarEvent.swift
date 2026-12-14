import Foundation

/// An event from the user's calendar, shown on the timeline as a reminder of what's on.
/// It is not a task: it is never saved, edited, scheduled around, listed or notified.
/// Times are minutes since 1970, like `TodoTask`.
struct CalendarEvent: Identifiable, Equatable {
    let id: String
    let title: String
    let start: Int
    let end: Int
}
