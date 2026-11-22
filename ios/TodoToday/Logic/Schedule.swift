import Foundation

/// Which part of a block is being dragged.
enum DragMode {
    case move   // the middle of the block
    case start  // the left edge
    case end    // the right edge
}

struct DragResult: Equatable {
    var start: Int
    var duration: Int
    /// True when the drag tried to overlap another task and was held back.
    var blocked: Bool
}

/// Scheduling rules: where tasks may go and how drags are constrained.
/// Pure functions of the task list, with no UI code.
enum Schedule {
    static let dayMinutes = 24 * 60
    static let step = 15
    static let defaultDuration = 60

    /// True if [start, start + duration) overlaps any task other than `id`.
    static func collides(_ tasks: [TodoTask], start: Int, duration: Int, ignoring id: UUID? = nil) -> Bool {
        tasks.contains { $0.id != id && start < $0.end && $0.start < start + duration }
    }

    /// First open slot at or after `from`. Prefers the full `wanted` length; if no gap
    /// is that long, falls back to the longest shorter gap (15 minutes minimum).
    /// Returns nil when the rest of the day is full.
    static func findOpenSlot(in tasks: [TodoTask], from: Int, wanted: Int = defaultDuration) -> Slot? {
        let first = ((from + step - 1) / step) * step
        var duration = wanted
        while duration >= step {
            var start = first
            while start + duration <= dayMinutes {
                if !collides(tasks, start: start, duration: duration) {
                    return Slot(start: start, duration: duration)
                }
                start += step
            }
            duration -= step
        }
        return nil
    }

    /// Applies a drag to a task.
    /// - origin: the task's slot when the drag began
    /// - delta: minutes the finger has travelled, already snapped to 15
    static func applyDrag(_ tasks: [TodoTask], id: UUID, mode: DragMode, origin: Slot, delta: Int) -> DragResult {
        let others = tasks.filter { $0.id != id }

        switch mode {
        case .move:
            let start = clamp(origin.start + delta, 0, dayMinutes - origin.duration)
            if !collides(others, start: start, duration: origin.duration) {
                return DragResult(start: start, duration: origin.duration, blocked: false)
            }
            let nearest = nearestFreeStart(others, target: start, duration: origin.duration, fallback: origin.start)
            return DragResult(start: nearest, duration: origin.duration, blocked: true)

        case .end:
            let nextStart = others.filter { $0.start >= origin.start }.map(\.start).min() ?? dayMinutes
            let limit = nextStart - origin.start
            let wanted = clamp(origin.duration + delta, step, dayMinutes - origin.start)
            return DragResult(start: origin.start, duration: min(wanted, limit), blocked: wanted > limit)

        case .start:
            let end = origin.start + origin.duration
            let previousEnd = others.filter { $0.start < origin.start }.map(\.end).max() ?? 0
            let wanted = clamp(origin.start + delta, 0, end - step)
            let start = max(wanted, previousEnd)
            return DragResult(start: start, duration: end - start, blocked: wanted < previousEnd)
        }
    }

    /// Minutes of tasks that fall between `from` and midnight.
    static func bookedAfter(_ tasks: [TodoTask], from: Double) -> Int {
        tasks.reduce(0) { sum, task in
            let start = max(Double(task.start), from)
            return sum + max(0, Int((Double(task.end) - start).rounded()))
        }
    }

    // MARK: - Helpers

    /// Closest free start to `target`. Candidates are the target itself and the spots
    /// flush against each neighbour, which lets a block hop past another one
    /// (re-ordering) without ever overlapping it.
    private static func nearestFreeStart(_ others: [TodoTask], target: Int, duration: Int, fallback: Int) -> Int {
        var candidates = [target, fallback]
        for task in others {
            candidates.append(task.start - duration)
            candidates.append(task.end)
        }

        var best: Int?
        for candidate in candidates
        where candidate >= 0 && candidate + duration <= dayMinutes
            && !collides(others, start: candidate, duration: duration) {
            if let current = best, abs(candidate - target) >= abs(current - target) { continue }
            best = candidate
        }
        return best ?? fallback
    }

    private static func clamp(_ value: Int, _ low: Int, _ high: Int) -> Int {
        min(high, max(low, value))
    }
}
