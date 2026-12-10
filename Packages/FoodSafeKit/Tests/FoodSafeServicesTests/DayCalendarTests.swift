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
}
