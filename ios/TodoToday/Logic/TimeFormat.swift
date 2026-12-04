import Foundation

/// Helpers for task times and their labels.
/// A time is a whole number of minutes since 1970 (UTC), so it can cross midnight
/// and survive time-zone and daylight-saving changes. Labels use the local clock.
enum TimeFormat {
    static func date(_ minutes: Int) -> Date {
        Date(timeIntervalSince1970: TimeInterval(minutes) * 60)
    }

    /// Now (or `date`) in minutes, with seconds as a fraction.
    static func minutesNow(_ date: Date = .now) -> Double {
        date.timeIntervalSince1970 / 60
    }

    /// → "9:30 AM", "12 AM".
    static func time(_ minutes: Int) -> String {
        let c = Calendar.current.dateComponents([.hour, .minute], from: date(minutes))
        let hours24 = c.hour ?? 0
        let mins = c.minute ?? 0
        let suffix = hours24 < 12 ? "AM" : "PM"
        let hours12 = hours24 % 12 == 0 ? 12 : hours24 % 12
        if mins == 0 { return "\(hours12) \(suffix)" }
        return "\(hours12):\(mins < 10 ? "0" : "")\(mins) \(suffix)"
    }

    static func range(start: Int, duration: Int) -> String {
        "\(time(start)) – \(time(start + duration))"
    }

    /// The range, prefixed with the day when it isn't today: "Tomorrow · 9 AM – 10 AM".
    static func rangeWithDay(start: Int, duration: Int, now: Date = .now) -> String {
        let range = range(start: start, duration: duration)
        let calendar = Calendar.current
        let day = date(start)
        if calendar.isDate(day, inSameDayAs: now) { return range }
        return "\(dayName(day, now: now)) · \(range)"
    }

    /// "Yesterday", "Tomorrow", or a short weekday such as "Thu".
    static func dayName(_ day: Date, now: Date = .now) -> String {
        let calendar = Calendar.current
        if calendar.isDate(day, inSameDayAs: now) { return "Today" }
        if calendar.isDateInTomorrow(day) { return "Tomorrow" }
        if calendar.isDateInYesterday(day) { return "Yesterday" }
        return day.formatted(.dateTime.weekday(.abbreviated))
    }

    /// "Thu 4", used on the ruler at midnight.
    static func shortDay(_ minutes: Int) -> String {
        date(minutes).formatted(.dateTime.weekday(.abbreviated).day())
    }

    /// True when `minutes` falls exactly on local midnight.
    static func isMidnight(_ minutes: Int) -> Bool {
        let c = Calendar.current.dateComponents([.hour, .minute], from: date(minutes))
        return c.hour == 0 && c.minute == 0
    }

    /// 75 → "1 hr 15 min", 45 → "45 min".
    static func duration(_ minutes: Int) -> String {
        let total = max(0, minutes)
        let h = total / 60
        let m = total % 60
        if h > 0 && m > 0 { return "\(h) hr \(m) min" }
        if h > 0 { return "\(h) hr" }
        return "\(m) min"
    }

    /// The next local :00 or :30 strictly after `minutes`. 10:12 → 10:30, 10:30 → 11:00.
    static func nextHalfHour(_ minutes: Double) -> Int {
        let offset = Double(TimeZone.current.secondsFromGMT(for: date(Int(minutes))) / 60)
        let local = minutes + offset
        return Int((local / 30).rounded(.down)) * 30 + 30 - Int(offset)
    }

    /// The start of the local hour containing `minutes`.
    static func startOfHour(_ minutes: Double) -> Int {
        let d = Date(timeIntervalSince1970: minutes * 60)
        let start = Calendar.current.dateInterval(of: .hour, for: d)?.start ?? d
        return Int((start.timeIntervalSince1970 / 60).rounded())
    }

    /// Local midnight at the start of `date`'s day, in minutes.
    static func startOfDay(_ date: Date = .now) -> Int {
        Int((Calendar.current.startOfDay(for: date).timeIntervalSince1970 / 60).rounded())
    }

    /// "Sunday, November 22"
    static func todayLabel(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.wide).month(.wide).day())
    }
}
