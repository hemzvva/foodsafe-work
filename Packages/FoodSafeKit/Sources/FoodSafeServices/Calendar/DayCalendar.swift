import FoodSafeCore
import Foundation

/// The one reader of the system calendar and time zone (ARCHITECTURE §4, C-6).
///
/// Every conversion between an instant and a day, a minute of the day or an
/// offset from UTC goes through this type, so no rule and no model reads
/// `Calendar.current` or `TimeZone.current` itself. A test makes one with a
/// calendar of its own time zone and gets the same answer on any machine.
public struct DayCalendar: Sendable {
    private let calendar: Calendar

    /// The phone's calendar and time zone, or the calendar given (a test
    /// gives its own).
    public init(calendar: Calendar = .current) {
        self.calendar = calendar
    }

    /// The calendar's identifier as the problem report writes it (B-25), for
    /// example `gregorian`.
    public var identifier: String {
        String(describing: calendar.identifier)
    }

    /// The day of an instant, in this calendar and time zone.
    ///
    /// An instant outside the years 1 to 9999 reads as the first or the last
    /// day, never a trap (C-8).
    public func day(for instant: Double) -> CalendarDay {
        let date = Date(timeIntervalSince1970: instant)
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        if let year = parts.year, let month = parts.month, let day = parts.day,
           let value = CalendarDay(year: year, month: month, day: day) {
            return value
        }
        return instant < 0 ? .first : .last
    }

    /// The minute of the day, 0 to 1439, of an instant (B-17).
    public func minuteOfDay(for instant: Double) -> Int {
        let date = Date(timeIntervalSince1970: instant)
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        let hour = min(max(parts.hour ?? 0, 0), 23)
        let minute = min(max(parts.minute ?? 0, 0), 59)
        return hour * 60 + minute
    }

    /// The offset from UTC in minutes at an instant, for the report's
    /// `Time zone:` line (B-25).
    public func offsetMinutes(for instant: Double) -> Int {
        calendar.timeZone.secondsFromGMT(for: Date(timeIntervalSince1970: instant)) / 60
    }
}
