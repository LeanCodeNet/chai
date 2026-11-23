import Foundation

/// A daily "keep awake" window, e.g. weekdays 09:00–18:00.
struct Schedule: Codable, Equatable {
    var isEnabled: Bool = false
    /// Calendar weekdays: 1 = Sunday … 7 = Saturday.
    var weekdays: Set<Int> = [2, 3, 4, 5, 6]
    /// Minutes since midnight.
    var startMinute: Int = 9 * 60
    var endMinute: Int = 18 * 60

    /// Whether `date` falls inside the window.
    /// Windows that cross midnight (e.g. 22:00–02:00) are supported; the
    /// part after midnight belongs to the previous day's schedule.
    func contains(_ date: Date, calendar: Calendar = .current) -> Bool {
        guard isEnabled, startMinute != endMinute else { return false }

        let parts = calendar.dateComponents([.weekday, .hour, .minute], from: date)
        guard let weekday = parts.weekday, let hour = parts.hour, let minute = parts.minute else {
            return false
        }
        let now = hour * 60 + minute

        if startMinute < endMinute {
            return weekdays.contains(weekday) && now >= startMinute && now < endMinute
        }

        // Overnight window.
        if now >= startMinute {
            return weekdays.contains(weekday)
        }
        if now < endMinute {
            let yesterday = weekday == 1 ? 7 : weekday - 1
            return weekdays.contains(yesterday)
        }
        return false
    }

    static func minuteToDate(_ minute: Int) -> Date {
        Calendar.current.date(
            bySettingHour: minute / 60, minute: minute % 60, second: 0, of: Date()
        ) ?? Date()
    }

    static func dateToMinute(_ date: Date) -> Int {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }
}
