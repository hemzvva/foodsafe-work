import FoodSafeCore
import Foundation

/// The one reader of the system calendar and time zone (ARCHITECTURE §4, C-6).
///
/// Every conversion between an instant and a day, a minute of the day or an
/// offset from UTC goes through this type, so no rule and no model reads
/// `Calendar.current` or `TimeZone.current` itself.
///
/// The day arithmetic is always Gregorian, in the phone's time zone, as
/// CORE-API §2.2 says: a phone set to the Buddhist, Hebrew or Japanese calendar
/// still gets the Gregorian day, or every days-left count would be wrong. The
/// phone's own calendar is kept only for what the system shows: the report's
/// `Calendar:` identifier (B-25) and the fields of a notification trigger
/// (B-17), which the system resolves in that calendar.
public struct DayCalendar: Sendable {
    /// Gregorian, in the phone's time zone: days, minutes and offsets.
    private let dayCalendar: Calendar
    /// The phone's calendar, for the identifier and the trigger fields.
    private let phoneCalendar: Calendar

    /// The phone's calendar and time zone.
    public init() {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = .current
        dayCalendar = gregorian
        phoneCalendar = .current
    }

    /// A calendar of a test: its time zone is the phone's, and it is what the
    /// identifier and the trigger fields report.
    public init(calendar: Calendar) {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        dayCalendar = gregorian
        phoneCalendar = calendar
    }

    /// The phone calendar's identifier as the problem report writes it (B-25),
    /// for example `gregorian`.
    public var identifier: String {
        String(describing: phoneCalendar.identifier)
    }

    /// The day of an instant, Gregorian and in the phone's time zone.
    ///
    /// An instant outside the years 1 to 9999 reads as the first or the last
    /// day, never a trap (C-8).
    public func day(for instant: Double) -> CalendarDay {
        let date = Date(timeIntervalSince1970: instant)
        let parts = dayCalendar.dateComponents([.year, .month, .day], from: date)
        if let year = parts.year, let month = parts.month, let day = parts.day,
           let value = CalendarDay(year: year, month: month, day: day) {
            return value
        }
        return instant < 0 ? .first : .last
    }

    /// The minute of the day, 0 to 1439, of an instant (B-17).
    public func minuteOfDay(for instant: Double) -> Int {
        let date = Date(timeIntervalSince1970: instant)
        let parts = dayCalendar.dateComponents([.hour, .minute], from: date)
        let hour = min(max(parts.hour ?? 0, 0), 23)
        let minute = min(max(parts.minute ?? 0, 0), 59)
        return hour * 60 + minute
    }

    /// The offset from UTC in minutes at an instant, for the report's
    /// `Time zone:` line (B-25).
    public func offsetMinutes(for instant: Double) -> Int {
        dayCalendar.timeZone.secondsFromGMT(for: Date(timeIntervalSince1970: instant)) / 60
    }

    /// The fields of a notification trigger for a day at a minute (B-17).
    ///
    /// The day is Gregorian; the year, month and day are written in the phone
    /// calendar, because `UNCalendarNotificationTrigger` resolves them there. A
    /// phone set to the Buddhist calendar would read a Gregorian year as a
    /// thousand years in the past and never fire.
    public func triggerComponents(for day: CalendarDay, minute: Int) -> DateComponents {
        let minute = min(max(minute, 0), 1439)
        var components = DateComponents()
        components.hour = minute / 60
        components.minute = minute % 60
        guard let date = date(for: day, minute: minute) else {
            components.year = day.year
            components.month = day.month
            components.day = day.day
            return components
        }
        let parts = phoneCalendar.dateComponents([.year, .month, .day], from: date)
        components.year = parts.year
        components.month = parts.month
        components.day = parts.day
        return components
    }

    /// The instant of a Gregorian day at a minute, in the phone's time zone.
    private func date(for day: CalendarDay, minute: Int) -> Date? {
        var components = DateComponents()
        components.year = day.year
        components.month = day.month
        components.day = day.day
        components.hour = minute / 60
        components.minute = minute % 60
        return dayCalendar.date(from: components)
    }
}
