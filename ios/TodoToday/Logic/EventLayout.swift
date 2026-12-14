import Foundation

/// Arranges calendar events, which may overlap each other, so every title can be read:
/// each overlapping event starts one title row lower than the one beneath it.
enum EventLayout {
    /// Keeps a very busy calendar from pushing the rest of the screen away.
    static let maxRows = 4

    struct Placed: Identifiable, Equatable {
        let event: CalendarEvent
        /// The part of the event inside the timeline's window.
        let slot: Slot
        let row: Int

        var id: String { event.id }
    }

    /// The events in drawing order: lower rows sit on top of higher ones.
    /// Past `maxRows`, an event shares whichever row frees up soonest.
    static func place(_ events: [CalendarEvent], in window: Schedule.Window) -> [Placed] {
        var rowEnds: [Int] = []
        var placed: [Placed] = []

        for event in events.sorted(by: { ($0.start, -$0.end, $0.id) < ($1.start, -$1.end, $1.id) }) {
            let start = max(event.start, window.lower)
            // At least one step wide, so a zero-length event can still be seen.
            let end = min(max(event.end, event.start + Schedule.step), window.upper)
            guard start < end else { continue }

            let row: Int
            if let free = rowEnds.firstIndex(where: { $0 <= start }) {
                row = free
            } else if rowEnds.count < maxRows {
                row = rowEnds.count
                rowEnds.append(end)
            } else {
                row = rowEnds.indices.min { rowEnds[$0] < rowEnds[$1] } ?? 0
            }
            rowEnds[row] = max(rowEnds[row], end)
            placed.append(Placed(event: event, slot: Slot(start: start, duration: end - start), row: row))
        }
        return placed.sorted { ($0.row, $0.slot.start) < ($1.row, $1.slot.start) }
    }
}
