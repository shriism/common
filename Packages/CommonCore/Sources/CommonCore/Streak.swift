import Foundation

/// A calendar day in the learner's own time zone.
public struct Day: Hashable, Comparable, Sendable {
    public let key: String

    public init(_ date: Date, calendar: Calendar = .current) {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        let c = gregorian.dateComponents([.year, .month, .day], from: date)
        key = String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }

    public init?(key: String) {
        guard key.split(separator: "-").compactMap({ Int($0) }).count == 3 else { return nil }
        self.key = key
    }

    public static func < (a: Day, b: Day) -> Bool { a.key < b.key }

    public func adding(_ days: Int) -> Day {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        let parts = key.split(separator: "-").compactMap { Int($0) }
        let date = utc.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: 12))!
        return Day(utc.date(byAdding: .day, value: days, to: date)!, calendar: utc)
    }
}

/// A forgiving streak: every seven days played earns a rest day (two at most), which
/// is spent automatically on a missed day.
public struct Streak: Equatable, Sendable {
    public private(set) var days = 0
    public private(set) var restDays = 0
    public private(set) var playedToday = false

    public init(activeDays: Set<Day>, today: Day) {
        playedToday = activeDays.contains(today)
        guard var day = activeDays.min() else { return }
        while day <= today {
            if activeDays.contains(day) {
                days += 1
                if days % 7 == 0 { restDays = min(2, restDays + 1) }
            } else if day < today, days > 0 {
                if restDays > 0 { restDays -= 1 } else { days = 0 }
            }
            day = day.adding(1)
        }
    }
}
