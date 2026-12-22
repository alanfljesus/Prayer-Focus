import Foundation

/// Prayer dates are Gregorian civil days in the user's current time zone.
/// Calendar arithmetic handles daylight-saving transitions and leap days.
struct PrayerDay {
    let now: Date
    let calendar: Calendar
    let history: Set<String>

    init(now: Date = Date(), zone: TimeZone = .current, history: [String]) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        self.calendar = calendar
        self.now = now
        self.history = Set(history)
    }

    func key(_ date: Date) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }

    var today: String { key(now) }
    var prayed: Bool { history.contains(today) }
    var afterPrayer: [String] { history.union([today]).sorted() }

    func needsShield(hasSelection: Bool) -> Bool { hasSelection && !prayed }

    func shifted(_ n: Int) -> Date {
        calendar.date(byAdding: .day, value: n, to: calendar.startOfDay(for: now))!
    }

    var week: [Date] {
        let daysFromMonday = (calendar.component(.weekday, from: now) + 5) % 7
        return (0..<7).map { shifted($0 - daysFromMonday) }
    }

    var streak: Int {
        var count = 0
        let offset = prayed ? 0 : -1
        while history.contains(key(shifted(offset - count))) { count += 1 }
        return count
    }

    func dailyIndex(count: Int) -> Int {
        let epoch = calendar.date(from: DateComponents(year: 2000, month: 1, day: 1))!
        let distance = calendar.dateComponents([.day], from: epoch, to: calendar.startOfDay(for: now)).day!
        return (distance % count + count) % count
    }
}
