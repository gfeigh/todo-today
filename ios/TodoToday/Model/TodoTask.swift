import Foundation

/// One block on today's timeline.
/// Times are minutes since midnight (0–1440), the same as the web app.
/// (Named TodoTask so it doesn't clash with Swift's built-in `Task`.)
struct TodoTask: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var start: Int
    var duration: Int
    var done = false
    var isSample = false

    var end: Int { start + duration }
    var slot: Slot { Slot(start: start, duration: duration) }
}

/// A start time and length, both in minutes.
struct Slot: Equatable {
    var start: Int
    var duration: Int
}
