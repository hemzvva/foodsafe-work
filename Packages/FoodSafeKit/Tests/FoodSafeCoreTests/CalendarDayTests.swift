import Testing
@testable import FoodSafeCore

/// The day-number anchors, the round trips, the refused dates and the clamped
/// arithmetic of CORE-API §2.2.
@Suite("CalendarDay")
struct CalendarDayTests {
    @Test("CalendarDay the day-number anchors", arguments: [
        ("0001-01-01", -719162), ("1900-03-01", -25508), ("1969-12-31", -1),
        ("1970-01-01", 0), ("2000-02-29", 11016), ("2000-03-01", 11017),
        ("2024-02-29", 19782), ("2026-04-18", 20561), ("2100-03-01", 47541),
        ("9999-12-31", 2932896),
    ])
    func anchors(iso: String, number: Int) throws {
        let day = try #require(CalendarDay(iso: iso))
        #expect(day.dayNumber == number)
        #expect(CalendarDay(dayNumber: number).iso == iso)
        #expect(CalendarDay(dayNumber: number).dayNumber == number)
    }

    @Test("CalendarDay refuses a date that does not exist or is not ASCII YYYY-MM-DD", arguments: [
        "2026-02-29", "2100-02-29", "2026-13-01", "2026-00-10", "2026-4-18",
        "2026/04/18", "20260418", " 2026-04-18", "0000-01-01", "2026-04-1８",
    ])
    func refused(iso: String) {
        #expect(CalendarDay(iso: iso) == nil)
    }

    @Test("CalendarDay accepts a leap day of a leap year")
    func leapDay() {
        #expect(CalendarDay(iso: "2024-02-29") != nil)
        #expect(CalendarDay(year: 2024, month: 2, day: 29) != nil)
        #expect(CalendarDay(year: 2023, month: 2, day: 29) == nil)
        #expect(CalendarDay(year: 0, month: 1, day: 1) == nil)
        #expect(CalendarDay(year: 10_000, month: 1, day: 1) == nil)
    }

    @Test("CalendarDay adding days across a month, a leap day and a century")
    func adding() throws {
        let cases = [
            ("2026-12-31", 1, "2027-01-01"),
            ("2024-02-28", 1, "2024-02-29"),
            ("2100-02-28", 1, "2100-03-01"),
            ("2026-04-18", -1, "2026-04-17"),
        ]
        for (start, days, want) in cases {
            let day = try #require(CalendarDay(iso: start))
            #expect(day.adding(days: days).iso == want)
        }
    }

    @Test("CalendarDay adding an extreme number does not trap")
    func addingExtreme() throws {
        let day = try #require(CalendarDay(iso: "2026-04-18"))
        #expect(day.adding(days: Int.max) == CalendarDay.last)
        #expect(day.adding(days: Int.min) == CalendarDay.first)
        #expect(CalendarDay(dayNumber: Int.max) == CalendarDay.last)
        #expect(CalendarDay(dayNumber: Int.min) == CalendarDay.first)
    }

    @Test("CalendarDay days since another day")
    func daysSince() throws {
        let today = try #require(CalendarDay(iso: "2026-04-18"))
        let later = try #require(CalendarDay(iso: "2026-04-20"))
        #expect(later.days(since: today) == 2)
        #expect(today.days(since: later) == -2)
        #expect(today.days(since: today) == 0)
    }

    @Test("CalendarDay the iso text is zero padded")
    func padded() throws {
        let day = try #require(CalendarDay(year: 7, month: 3, day: 9))
        #expect(day.iso == "0007-03-09")
        #expect(CalendarDay(iso: day.iso) == day)
    }
}
