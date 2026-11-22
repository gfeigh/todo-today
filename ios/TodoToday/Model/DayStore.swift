import Foundation
import Observation

/// The app's main state: today's tasks and whether the day has been planned.
/// Saved on the device after every change and cleared when the date rolls over.
@MainActor
@Observable
final class DayStore {
    private(set) var tasks: [TodoTask] = []
    private(set) var planned = false
    private(set) var dayKey = TimeFormat.dayKey()

    private let notifications: NotificationScheduler
    private let storageKey = "todo-today.day.v1"

    private struct SavedDay: Codable {
        var dayKey: String
        var tasks: [TodoTask]
        var planned: Bool
    }

    init(notifications: NotificationScheduler) {
        self.notifications = notifications

        if let data = UserDefaults.standard.data(forKey: storageKey),
           let saved = try? JSONDecoder().decode(SavedDay.self, from: data) {
            // A saved day from yesterday is simply ignored: start fresh.
            if saved.dayKey == dayKey {
                tasks = saved.tasks
                planned = saved.planned
            }
        } else {
            // First launch: a few sample tasks to show how dragging works.
            tasks = Self.sampleTasks()
            save()
        }
    }

    // MARK: - Changes

    /// Adds a task at the next half hour (or the next open gap after it).
    /// Returns false when there is no room left before midnight.
    @discardableResult
    func addTask(named name: String) -> Bool {
        let from = TimeFormat.nextHalfHour(TimeFormat.minutesNow())
        guard let slot = Schedule.findOpenSlot(in: tasks, from: from) else { return false }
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

    /// Clears everything if the date has changed. Returns true when it did.
    @discardableResult
    func resetIfNewDay() -> Bool {
        let today = TimeFormat.dayKey()
        guard today != dayKey else { return false }
        dayKey = today
        tasks = []
        planned = false
        notifications.clearAll()
        save()
        return true
    }

    /// Saves and refreshes the scheduled notifications.
    func commit() {
        save()
        notifications.sync(tasks: tasks, planned: planned)
    }

    // MARK: - Private

    private func save() {
        let saved = SavedDay(dayKey: dayKey, tasks: tasks, planned: planned)
        if let data = try? JSONEncoder().encode(saved) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    private static func sampleTasks() -> [TodoTask] {
        let samples = [
            ("Reply to the email I keep avoiding", 60),
            ("Laundry, start to finish", 45),
            ("Read 20 pages", 30),
        ]
        var result: [TodoTask] = []
        var cursor = TimeFormat.nextHalfHour(TimeFormat.minutesNow())
        for (name, duration) in samples {
            guard let slot = Schedule.findOpenSlot(in: result, from: cursor, wanted: duration) else { break }
            result.append(TodoTask(name: name, start: slot.start, duration: slot.duration, isSample: true))
            cursor = slot.start + slot.duration + 30
        }
        return result
    }
}
