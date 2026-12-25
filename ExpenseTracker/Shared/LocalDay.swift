import Foundation

/// A Gregorian calendar day with no time or time zone, so it never shifts when the user travels.
nonisolated struct LocalDay: Hashable, Sendable {
    let year: Int
    let month: Int
    let day: Int

    /// Nil if the day does not exist, such as 30 February.
    init?(year: Int, month: Int, day: Int) {
        guard (1...9999).contains(year), (1...12).contains(month),
            (1...Self.numberOfDays(inMonth: month, year: year)).contains(day)
        else { return nil }
        self.init(uncheckedYear: year, month: month, day: day)
    }

    /// The day it is at `date` in the given time zone.
    init(_ date: Date, in timeZone: TimeZone) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        self.init(
            uncheckedYear: calendar.component(.year, from: date),
            month: calendar.component(.month, from: date),
            day: calendar.component(.day, from: date)
        )
    }

    /// Noon on this day, for controls that need a `Date`. Noon exists on every day, while daylight saving time
    /// can skip midnight. Nil only if the calendar cannot make the date.
    func noon(in timeZone: TimeZone) -> Date? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))
    }

    /// The day as one number that sorts correctly, such as 20261224.
    var number: Int { year * 10_000 + month * 100 + day }

    /// Nil if the number is not a real day.
    init?(number: Int) {
        self.init(year: number / 10_000, month: number / 100 % 100, day: number % 100)
    }

    /// The day's date for display, such as "22 Dec 2026".
    func formatted(locale: Locale = .current) -> String {
        // Any fixed time zone works, as long as the same one is used to create the date and to show it.
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        guard let date = calendar.date(from: DateComponents(year: year, month: month, day: day)) else {
            return "\(year)-\(month)-\(day)"
        }
        return date.formatted(
            Date.FormatStyle(date: .abbreviated, locale: locale, calendar: calendar, timeZone: .gmt))
    }

    /// Nil for the first supported day, 1 January of year 1.
    var previous: LocalDay? {
        if day > 1 { return LocalDay(year: year, month: month, day: day - 1) }
        let (lastYear, lastMonth) = month > 1 ? (year, month - 1) : (year - 1, 12)
        return LocalDay(year: lastYear, month: lastMonth, day: 1)?.wholeMonth.upperBound
    }

    private init(uncheckedYear year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    static func today(now: Date = .now, in timeZone: TimeZone = .current) -> LocalDay {
        LocalDay(now, in: timeZone)
    }

    /// The first to the last day of this day's month.
    var wholeMonth: ClosedRange<LocalDay> {
        let first = LocalDay(uncheckedYear: year, month: month, day: 1)
        let last = LocalDay(
            uncheckedYear: year, month: month, day: Self.numberOfDays(inMonth: month, year: year))
        return first...last
    }

    private static func numberOfDays(inMonth month: Int, year: Int) -> Int {
        switch month {
        case 2:
            let isLeapYear = (year.isMultiple(of: 4) && !year.isMultiple(of: 100)) || year.isMultiple(of: 400)
            return isLeapYear ? 29 : 28
        case 4, 6, 9, 11: return 30
        default: return 31
        }
    }
}

nonisolated extension LocalDay: Comparable {
    static func < (lhs: LocalDay, rhs: LocalDay) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }
}
