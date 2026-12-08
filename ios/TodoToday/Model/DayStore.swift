import Foundation
import Observation

/// The app's main state: the tasks and whether they've been planned.
/// Saved on the device after every change. Tasks are removed 12 hours after they end.
@MainActor
@Observable
final class DayStore {
    private(set) var tasks: [TodoTask] = []
    private(set) var planned = false
    /// The time the user picked for new tasks to land from. Ignored once it has passed.
    private(set) var startTime: Int?

    private let notifications: NotificationScheduler
    private let storageKey = "todo-today.tasks.v2"
    /// The old format: one calendar day, times in minutes since midnight.
    private let legacyKey = "todo-today.day.v1"

    private struct Saved: Codable {
        var tasks: [TodoTask]
        var planned: Bool
        var startTime: Int?
    }

    private struct LegacyDay: Codable {
        var dayKey: String
        var tasks: [TodoTask]
        var planned: Bool
    }

    init(notifications: NotificationScheduler) {
        self.notifications = notifications
        let defaults = UserDefaults.standard

        if let data = defaults.data(forKey: storageKey),
           let saved = try? JSONDecoder().decode(Saved.self, from: data) {
            tasks = saved.tasks
            planned = saved.planned
            startTime = saved.startTime
        } else if let data = defaults.data(forKey: legacyKey) {
            // Upgrade: keep today's tasks, converted to real times.
            if let legacy = try? JSONDecoder().decode(LegacyDay.self, from: data),
               legacy.dayKey == Self.legacyDayKey() {
                let midnight = TimeFormat.startOfDay()
                tasks = legacy.tasks.map { task in
                    var task = task
                    task.start += midnight
                    return task
                }
                planned = legacy.planned
            }
            defaults.removeObject(forKey: legacyKey)
            save()
        } else {
            // First launch: a few sample tasks to show how dragging works.
            tasks = Self.sampleTasks()
            save()
        }
        removeExpired()
    }

    // MARK: - Changes

    /// The picked start time, unless it has already passed.
    func activeStartTime(now: Date = .now) -> Int? {
        guard let startTime, Double(startTime) > TimeFormat.minutesNow(now) else { return nil }
        return startTime
    }

    /// Where the search for a new task's slot begins: the picked start time, or else the next half hour.
    func landingTime(now: Date = .now) -> Int {
        activeStartTime(now: now) ?? TimeFormat.nextHalfHour(TimeFormat.minutesNow(now))
    }

    /// Sets where new tasks land. Pass nil to go back to the next half hour.
    func setStartTime(_ minutes: Int?) {
        startTime = minutes
        save()
    }

    /// Adds a task at the start time (or the next open gap after it).
    /// Returns false when there is no room left in the next 24 hours.
    @discardableResult
    func addTask(named name: String) -> Bool {
        let window = Schedule.Window()
        guard let slot = Schedule.findOpenSlot(in: tasks, from: landingTime(), upper: window.upper) else { return false }
        tasks.append(TodoTask(name: name, start: slot.start, duration: slot.duration))
        commit()
        return true
    }

    /// Moves or resizes a task while a drag is in progress. Call `commit()` when it ends.
    func setSlot(_ slot: Slot, for id: UUID) {
        guard let index = tasks.firstIndex(where: { $0.id == id }) else { return }
        tasks[index].start = slot.start
        tasks[index].duration = slot.duration
    }

    func toggleDone(_ id: UUID) {
        guard let index = tasks.firstIndex(where: { $0.id == id }) else { return }
        tasks[index].done.toggle()
        commit()
    }

    func remove(_ id: UUID) {
        tasks.removeAll { $0.id == id }
        commit()
    }

    func clearSamples() {
        tasks.removeAll { $0.isSample }
        commit()
    }

    func planDay() {
        planned = true
        commit()
    }

    /// Removes tasks that ended 12 or more hours ago. Returns true when any were removed.
    @discardableResult
    func removeExpired(now: Date = .now) -> Bool {
        let cutoff = TimeFormat.minutesNow(now) - Double(Schedule.keepPastMinutes)
        let before = tasks.count
        tasks.removeAll { Double($0.end) <= cutoff }
        guard tasks.count != before else { return false }
        if tasks.isEmpty { planned = false }
        commit()
        return true
    }

    /// Saves and refreshes the scheduled notifications.
    func commit() {
        save()
        notifications.sync(tasks: tasks, planned: planned)
    }

    // MARK: - Private

    private func save() {
        let saved = Saved(tasks: tasks, planned: planned, startTime: startTime)
        if let data = try? JSONEncoder().encode(saved) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    /// The day key the old format used, e.g. "2026-11-22".
    private static func legacyDayKey(_ date: Date = .now) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return "\(c.year ?? 0)-\(c.month ?? 0)-\(c.day ?? 0)"
    }

    private static func sampleTasks() -> [TodoTask] {
        let samples = [
            ("Reply to the email I keep avoiding", 60),
            ("Laundry, start to finish", 45),
            ("Read 20 pages", 30),
        ]
        let upper = Schedule.Window().upper
        var result: [TodoTask] = []
        var cursor = TimeFormat.nextHalfHour(TimeFormat.minutesNow())
        for (name, duration) in samples {
            guard let slot = Schedule.findOpenSlot(in: result, from: cursor, upper: upper, wanted: duration) else { break }
            result.append(TodoTask(name: name, start: slot.start, duration: slot.duration, isSample: true))
            cursor = slot.start + slot.duration + 30
        }
        return result
    }
}
