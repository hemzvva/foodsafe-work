import FoodSafeCore
import Foundation
import Testing
@testable import FoodSafeServices

@Suite("DayCalendar")
struct DayCalendarTests {
    /// 2026-04-18T10:00:00Z.
    private static let instant: Double = 1_776_506_400

    private func calendar(offsetHours: Int) throws -> DayCalendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(secondsFromGMT: offsetHours * 3600))
        return DayCalendar(calendar: calendar)
    }

    @Test("B-18 the same instant is a different day at UTC-11 and UTC+14")
    func dayAcrossTimeZones() throws {
        #expect(try calendar(offsetHours: -11).day(for: Self.instant).iso == "2026-04-17")
        #expect(try calendar(offsetHours: 0).day(for: Self.instant).iso == "2026-04-18")
        #expect(try calendar(offsetHours: 14).day(for: Self.instant).iso == "2026-04-19")
    }

    @Test("B-17 the minute of the day follows the time zone")
    func minuteOfDay() throws {
        #expect(try calendar(offsetHours: 0).minuteOfDay(for: Self.instant) == 600)
        #expect(try calendar(offsetHours: 1).minuteOfDay(for: Self.instant) == 660)
        #expect(try calendar(offsetHours: -11).minuteOfDay(for: Self.instant) == 23 * 60)
    }

    @Test("B-25 the offset from UTC is in minutes")
    func offsetMinutes() throws {
        #expect(try calendar(offsetHours: 0).offsetMinutes(for: Self.instant) == 0)
        #expect(try calendar(offsetHours: 1).offsetMinutes(for: Self.instant) == 60)
        #expect(try calendar(offsetHours: 14).offsetMinutes(for: Self.instant) == 840)
        #expect(try calendar(offsetHours: -11).offsetMinutes(for: Self.instant) == -660)
    }

    @Test("B-25 the calendar identifier is its case name")
    func identifier() throws {
        #expect(try calendar(offsetHours: 0).identifier == "gregorian")
    }

    @Test("CORE-API §2.2 a Buddhist phone still gives the Gregorian day")
    func nonGregorianDay() throws {
        var buddhist = Calendar(identifier: .buddhist)
        buddhist.timeZone = try #require(TimeZone(secondsFromGMT: 0))
        let day = DayCalendar(calendar: buddhist)
        // CalendarDay is Gregorian: the Buddhist year would be 2569.
        #expect(day.day(for: Self.instant).iso == "2026-04-18")
        #expect(day.identifier == "buddhist")
    }

    @Test("B-17 the trigger fields are written in the phone's calendar")
    func triggerFields() throws {
        var buddhist = Calendar(identifier: .buddhist)
        buddhist.timeZone = try #require(TimeZone(secondsFromGMT: 0))
        let day = DayCalendar(calendar: buddhist)
        let components = day.triggerComponents(for: CalendarDay(dayNumber: 20_561), minute: 1080)
        #expect(components.hour == 18)
        #expect(components.minute == 0)
        // The system resolves these fields in the Buddhist calendar: they must
        // land on 2026-04-18 18:00 UTC, not on a Buddhist year 2026.
        let date = try #require(buddhist.date(from: components))
        #expect(date == Date(timeIntervalSince1970: 1_776_535_200))
    }

    @Test("B-17 the trigger fields of a Gregorian phone are the day itself")
    func triggerFieldsGregorian() throws {
        let components = try calendar(offsetHours: 0).triggerComponents(for: CalendarDay(dayNumber: 20_561), minute: 1080)
        #expect(components.year == 2026)
        #expect(components.month == 4)
        #expect(components.day == 18)
        #expect(components.hour == 18)
        #expect(components.minute == 0)
    }
}
