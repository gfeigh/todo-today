import Foundation

/// Arranges calendar events, which may overlap each other, so every title can be read:
/// each overlapping event starts one title row lower than the one beneath it.
enum EventLayout {
    /// Keeps a very busy calendar from squashing the tasks.
    static let maxRows = 2

    struct Placed: Identifiable, Equatable {
        let event: CalendarEvent
        /// The part of the event inside the timeline's window.
        let slot: Slot
        let row: Int
        /// Events in the same row, drawn earlier, that this one overlaps and may hide.
        /// Only happens past `maxRows`, when events have to share a row.
        let covered: [CalendarEvent]

        var id: String { event.id }
    }

    /// The events in drawing order: each row is drawn over the rows before it.
    /// Past `maxRows`, an event shares whichever row frees up soonest.
    static func place(_ events: [CalendarEvent], in window: Schedule.Window) -> [Placed] {
        var rowEnds: [Int] = []
        var rows: [(event: CalendarEvent, slot: Slot, row: Int)] = []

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
            rows.append((event, Slot(start: start, duration: end - start), row))
        }

        // Sorting by row is stable here because events were added in start order.
        let ordered = rows.enumerated()
            .sorted { ($0.element.row, $0.offset) < ($1.element.row, $1.offset) }
            .map(\.element)

        return ordered.enumerated().map { index, item in
            let covered = ordered[..<index]
                .filter { $0.row == item.row && overlaps($0.slot, item.slot) }
                .map(\.event)
            return Placed(event: item.event, slot: item.slot, row: item.row, covered: covered)
        }
    }

    private static func overlaps(_ a: Slot, _ b: Slot) -> Bool {
        a.start < b.start + b.duration && b.start < a.start + a.duration
    }
}
