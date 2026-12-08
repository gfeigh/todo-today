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
    static let step = 15
    static let defaultDuration = 60
    /// How far ahead tasks can be scheduled.
    static let horizonMinutes = 24 * 60
    /// How long a task stays after it ends before it's removed.
    static let keepPastMinutes = 12 * 60

    /// The span the timeline shows and tasks may occupy: from 12 hours ago
    /// (rounded down to the hour) to 24 hours from now (rounded up to 15 minutes).
    struct Window: Equatable {
        var lower: Int
        var upper: Int

        init(now: Date = .now) {
            let minutes = TimeFormat.minutesNow(now)
            lower = TimeFormat.startOfHour(minutes) - Schedule.keepPastMinutes
            upper = Int((minutes / Double(Schedule.step)).rounded(.up)) * Schedule.step + Schedule.horizonMinutes
        }
    }

    /// The times a user can pick for new tasks to land: every quarter hour in the
    /// next 24 hours, soonest first, so each time of day appears exactly once.
    static func startTimeOptions(now: Date = .now) -> [Int] {
        let upper = Window(now: now).upper
        return Array(stride(from: upper - horizonMinutes, to: upper, by: step))
    }

    /// True if [start, start + duration) overlaps any task other than `id`.
    static func collides(_ tasks: [TodoTask], start: Int, duration: Int, ignoring id: UUID? = nil) -> Bool {
        tasks.contains { $0.id != id && start < $0.end && $0.start < start + duration }
    }

    /// First open slot at or after `from`. Prefers the full `wanted` length; if no gap
    /// is that long, falls back to the longest shorter gap (15 minutes minimum).
    /// Returns nil when there's no room before `upper`.
    static func findOpenSlot(in tasks: [TodoTask], from: Int, upper: Int, wanted: Int = defaultDuration) -> Slot? {
        let first = ((from + step - 1) / step) * step
        var duration = wanted
        while duration >= step {
            var start = first
            while start + duration <= upper {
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
    /// - window: the earliest start and latest end allowed
    static func applyDrag(_ tasks: [TodoTask], id: UUID, mode: DragMode, origin: Slot, delta: Int, window: Window) -> DragResult {
        let others = tasks.filter { $0.id != id }

        switch mode {
        case .move:
            let start = clamp(origin.start + delta, window.lower, window.upper - origin.duration)
            if !collides(others, start: start, duration: origin.duration) {
                return DragResult(start: start, duration: origin.duration, blocked: false)
            }
            let nearest = nearestFreeStart(others, target: start, duration: origin.duration, fallback: origin.start, window: window)
            return DragResult(start: nearest, duration: origin.duration, blocked: true)

        case .end:
            let nextStart = others.filter { $0.start >= origin.start }.map(\.start).min() ?? window.upper
            let limit = min(nextStart, window.upper) - origin.start
            let wanted = clamp(origin.duration + delta, step, max(step, window.upper - origin.start))
            return DragResult(start: origin.start, duration: min(wanted, limit), blocked: wanted > limit)

        case .start:
            let end = origin.start + origin.duration
            let earliest = min(window.lower, origin.start)
            let previousEnd = others.filter { $0.start < origin.start }.map(\.end).max() ?? earliest
            let wanted = clamp(origin.start + delta, earliest, end - step)
            let start = max(wanted, previousEnd)
            return DragResult(start: start, duration: end - start, blocked: wanted < previousEnd)
        }
    }

    /// Minutes of tasks that fall between `from` and `until`.
    static func booked(_ tasks: [TodoTask], from: Double, until: Int) -> Int {
        tasks.reduce(0) { sum, task in
            let start = max(Double(task.start), from)
            let end = min(Double(task.end), Double(until))
            return sum + max(0, Int((end - start).rounded()))
        }
    }

    // MARK: - Helpers

    /// Closest free start to `target`. Candidates are the target itself and the spots
    /// flush against each neighbour, which lets a block hop past another one
    /// (re-ordering) without ever overlapping it.
    private static func nearestFreeStart(_ others: [TodoTask], target: Int, duration: Int, fallback: Int, window: Window) -> Int {
        var candidates = [target, fallback]
        for task in others {
            candidates.append(task.start - duration)
            candidates.append(task.end)
        }

        var best: Int?
        for candidate in candidates
        where candidate >= window.lower && candidate + duration <= window.upper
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
