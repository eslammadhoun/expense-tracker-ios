import Foundation
import Testing

@testable import ExpenseTracker

struct LocalDayTests {
    @Test func oneMomentIsADifferentDayInAnotherTimeZone() throws {
        let moment = try Date("2026-01-31T22:30:00Z", strategy: .iso8601)
        let jerusalem = try #require(TimeZone(identifier: "Asia/Jerusalem"))
        #expect(LocalDay.today(now: moment, in: .gmt) == LocalDay(year: 2026, month: 1, day: 31))
        #expect(LocalDay.today(now: moment, in: jerusalem) == LocalDay(year: 2026, month: 2, day: 1))
    }

    @Test(arguments: [
        (2026, 2, 29), (2100, 2, 29), (2026, 4, 31), (2026, 13, 1), (2026, 0, 1), (2026, 1, 0), (0, 1, 1),
    ])
    func rejectsDaysThatDoNotExist(year: Int, month: Int, day: Int) {
        #expect(LocalDay(year: year, month: month, day: day) == nil)
    }

    @Test(arguments: [(2026, 1, 31), (2026, 2, 28), (2028, 2, 29), (2000, 2, 29), (2026, 4, 30), (2026, 12, 31)])
    func wholeMonthEndsOnItsLastDay(year: Int, month: Int, lastDay: Int) throws {
        let days = try #require(LocalDay(year: year, month: month, day: 10)).wholeMonth
        #expect(days.lowerBound == LocalDay(year: year, month: month, day: 1))
        #expect(days.upperBound == LocalDay(year: year, month: month, day: lastDay))
    }

    @Test func sortsByYearThenMonthThenDay() throws {
        let newYearsEve = try #require(LocalDay(year: 2026, month: 12, day: 31))
        let newYear = try #require(LocalDay(year: 2027, month: 1, day: 1))
        let february = try #require(LocalDay(year: 2027, month: 2, day: 1))
        #expect([february, newYearsEve, newYear].sorted() == [newYearsEve, newYear, february])
        #expect(!newYearsEve.wholeMonth.contains(newYear))
    }

    @Test func convertsToANumberAndBack() throws {
        let day = try #require(LocalDay(year: 2026, month: 2, day: 5))
        #expect(day.number == 20_260_205)
        #expect(LocalDay(number: 20_260_205) == day)
    }

    @Test(arguments: [0, -20_260_205, 20_260_230, 20_261_301])
    func rejectsNumbersThatAreNotDays(number: Int) {
        #expect(LocalDay(number: number) == nil)
    }

    @Test(arguments: [
        (20_261_225, 20_261_224), (20_260_301, 20_260_228), (20_280_301, 20_280_229), (20_270_101, 20_261_231),
    ])
    func findsThePreviousDay(number: Int, expected: Int) {
        #expect(LocalDay(number: number)?.previous?.number == expected)
    }

    @Test func formatsTheSameDayItStores() throws {
        let day = try #require(LocalDay(year: 2026, month: 12, day: 5))
        #expect(day.formatted(locale: Locale(identifier: "en_US")) == "Dec 5, 2026")
        // Saudi settings may use the Islamic calendar, but our days are always Gregorian.
        #expect(day.formatted(locale: Locale(identifier: "en_SA@calendar=islamic")).contains("2026"))
    }

    /// Clocks skip midnight in Beirut on 29 March 2026, and Kiritimati is 14 hours ahead of GMT.
    @Test(arguments: ["Asia/Beirut", "Pacific/Kiritimati", "Pacific/Pago_Pago", "GMT"])
    func noonIsOnTheSameDay(zone: String) throws {
        let timeZone = try #require(TimeZone(identifier: zone))
        let day = try #require(LocalDay(year: 2026, month: 3, day: 29))
        #expect(LocalDay(try #require(day.noon(in: timeZone)), in: timeZone) == day)
    }
}
