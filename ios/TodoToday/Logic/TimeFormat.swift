import Foundation

/// Helpers for "minutes since midnight" times and their labels.
enum TimeFormat {
    /// 570 → "9:30 AM", 1440 → "12 AM".
    static func time(_ minutes: Int) -> String {
        let day = Schedule.dayMinutes
        let m = ((minutes % day) + day) % day
        let hours24 = m / 60
        let mins = m % 60
        let suffix = hours24 < 12 ? "AM" : "PM"
        let hours12 = hours24 % 12 == 0 ? 12 : hours24 % 12
        if mins == 0 { return "\(hours12) \(suffix)" }
        return "\(hours12):\(mins < 10 ? "0" : "")\(mins) \(suffix)"
    }

    static func range(start: Int, duration: Int) -> String {
        "\(time(start)) – \(time(start + duration))"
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

    /// Minutes since midnight, with seconds as a fraction.
    static func minutesNow(_ date: Date = .now) -> Double {
        let c = Calendar.current.dateComponents([.hour, .minute, .second], from: date)
        return Double((c.hour ?? 0) * 60 + (c.minute ?? 0)) + Double(c.second ?? 0) / 60
    }

    /// The next :00 or :30 strictly after `minutes`. 10:12 → 10:30, 10:30 → 11:00.
    static func nextHalfHour(_ minutes: Double) -> Int {
        Int((minutes / 30).rounded(.down)) * 30 + 30
    }

    /// Changes once per calendar day, e.g. "2026-11-22".
    static func dayKey(_ date: Date = .now) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return "\(c.year ?? 0)-\(c.month ?? 0)-\(c.day ?? 0)"
    }

    /// Today's date at the given minute, e.g. for scheduling a notification.
    static func dateToday(atMinute minute: Int, now: Date = .now) -> Date? {
        Calendar.current.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: now)
    }

    /// "Sunday, November 22"
    static func todayLabel(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.wide).month(.wide).day())
    }
}
