import Foundation

func day(_ iso: String, _ days: [String] = [], _ zone: String = "America/New_York") -> PrayerDay {
    PrayerDay(now: ISO8601DateFormatter().date(from: iso)!, zone: TimeZone(identifier: zone)!, history: days)
}
let morning = day("2026-02-01T14:00:00Z")
precondition(morning.streak == 0 && !morning.prayed)
precondition(!morning.needsShield(hasSelection: false))
precondition(morning.needsShield(hasSelection: true))
let done = day("2026-02-02T04:59:59Z", morning.afterPrayer)
precondition(done.prayed && done.streak == 1 && done.afterPrayer == morning.afterPrayer)
precondition(!done.needsShield(hasSelection: true))
let midnight = day("2026-02-02T05:00:00Z",done.afterPrayer)
precondition(midnight.needsShield(hasSelection: true) && midnight.streak == 1)
precondition(midnight.dailyIndex(count: 21) != done.dailyIndex(count: 21))
precondition(day("2026-02-02T15:00:00Z",midnight.afterPrayer).streak == 2)
precondition(day("2026-02-04T15:00:00Z",midnight.afterPrayer).streak == 0)
precondition(day("2026-02-02T05:00:00Z",done.afterPrayer,"America/Los_Angeles").prayed)
let leap = day("2024-03-01T15:00:00Z",["2024-02-28","2024-02-29","2024-03-01"])
precondition(leap.streak == 3)
for date in ["2026-03-08T17:00:00Z","2026-11-01T17:00:00Z","2026-01-04T08:00:00Z"] {
    let sample = day(date)
    let week = sample.week.map(sample.key)
    precondition(Set(week).count == 7 && week.last == sample.today)
    precondition(day(date,week + week).streak == 7)
}
print("Passed day, shield decision, unlock, repeat, rollover, missed day, time zone, leap year and DST checks.")
