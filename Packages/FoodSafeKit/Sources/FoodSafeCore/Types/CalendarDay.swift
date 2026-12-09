/// One day of the proleptic Gregorian calendar, with no time and no time zone.
///
/// The day number counts days since 1970-01-01 and is computed with integer
/// arithmetic only (CORE-API §2.2). Services turns the phone's clock and time
/// zone into a day; Core never reads either (C-6).
public struct CalendarDay: Sendable, Hashable, Comparable {
    /// The year, 1 to 9999.
    public let year: Int
    /// The month, 1 to 12.
    public let month: Int
    /// The day of the month, 1 to its last day.
    public let day: Int

    /// Makes a day, or returns nil for a date that does not exist.
    public init?(year: Int, month: Int, day: Int) {
        guard (1...9999).contains(year), (1...12).contains(month) else { return nil }
        guard (1...Self.daysInMonth(year: year, month: month)).contains(day) else { return nil }
        self.year = year
        self.month = month
        self.day = day
    }

    /// Reads exactly `YYYY-MM-DD`, with ASCII digits only.
    public init?(iso: String) {
        let scalars = Array(iso.unicodeScalars)
        guard scalars.count == 10,
              Self.isDigit(scalars[0]), Self.isDigit(scalars[1]),
              Self.isDigit(scalars[2]), Self.isDigit(scalars[3]),
              scalars[4] == "-",
              Self.isDigit(scalars[5]), Self.isDigit(scalars[6]),
              scalars[7] == "-",
              Self.isDigit(scalars[8]), Self.isDigit(scalars[9])
        else { return nil }
        func number(_ range: Range<Int>) -> Int {
            range.reduce(0) { $0 * 10 + Int(scalars[$1].value - 48) }
        }
        self.init(year: number(0..<4), month: number(5..<7), day: number(8..<10))
    }

    /// Makes the day of a day number, clamped to 0001-01-01 ... 9999-12-31.
    public init(dayNumber: Int) {
        let clamped = min(max(dayNumber, Self.firstNumber), Self.lastNumber)
        let (year, month, day) = Self.civil(from: clamped)
        self.year = year
        self.month = month
        self.day = day
    }

    /// Days since 1970-01-01.
    public var dayNumber: Int {
        Self.daysFromCivil(year: year, month: month, day: day)
    }

    /// The zero-padded `YYYY-MM-DD` text.
    public var iso: String {
        "\(Self.padded(year, 4))-\(Self.padded(month, 2))-\(Self.padded(day, 2))"
    }

    /// The day `days` later, clamped to the representable range.
    public func adding(days: Int) -> CalendarDay {
        let clamped = min(max(days, -4_000_000), 4_000_000)
        return CalendarDay(dayNumber: dayNumber + clamped)
    }

    /// The number of days from `other` to this day.
    public func days(since other: CalendarDay) -> Int {
        dayNumber - other.dayNumber
    }

    /// 0001-01-01.
    public static let first = CalendarDay(uncheckedDayNumber: firstNumber)
    /// 9999-12-31.
    public static let last = CalendarDay(uncheckedDayNumber: lastNumber)

    public static func < (lhs: CalendarDay, rhs: CalendarDay) -> Bool {
        lhs.dayNumber < rhs.dayNumber
    }

    // MARK: - Integer calendar arithmetic

    private static let firstNumber = daysFromCivil(year: 1, month: 1, day: 1)
    private static let lastNumber = daysFromCivil(year: 9999, month: 12, day: 31)

    private init(uncheckedDayNumber: Int) {
        let (year, month, day) = Self.civil(from: uncheckedDayNumber)
        self.year = year
        self.month = month
        self.day = day
    }

    private static func isDigit(_ scalar: Unicode.Scalar) -> Bool {
        ("0"..."9").contains(scalar)
    }

    private static func padded(_ value: Int, _ width: Int) -> String {
        var text = "\(value)"
        while text.count < width { text = "0" + text }
        return text
    }

    private static func isLeap(_ year: Int) -> Bool {
        (year % 4 == 0 && year % 100 != 0) || year % 400 == 0
    }

    private static func daysInMonth(year: Int, month: Int) -> Int {
        switch month {
        case 2: return isLeap(year) ? 29 : 28
        case 4, 6, 9, 11: return 30
        default: return 31
        }
    }

    /// Days since 1970-01-01 of a civil date (Howard Hinnant's algorithm).
    private static func daysFromCivil(year: Int, month: Int, day: Int) -> Int {
        let y = year - (month <= 2 ? 1 : 0)
        let era = (y >= 0 ? y : y - 399) / 400
        let yearOfEra = y - era * 400
        let dayOfYear = (153 * (month + (month > 2 ? -3 : 9)) + 2) / 5 + day - 1
        let dayOfEra = yearOfEra * 365 + yearOfEra / 4 - yearOfEra / 100 + dayOfYear
        return era * 146097 + dayOfEra - 719468
    }

    /// The civil date of a day number (the inverse of `daysFromCivil`).
    private static func civil(from dayNumber: Int) -> (year: Int, month: Int, day: Int) {
        let z = dayNumber + 719468
        let era = (z >= 0 ? z : z - 146096) / 146097
        let dayOfEra = z - era * 146097
        let yearOfEra = (dayOfEra - dayOfEra / 1460 + dayOfEra / 36524 - dayOfEra / 146096) / 365
        let year = yearOfEra + era * 400
        let dayOfYear = dayOfEra - (365 * yearOfEra + yearOfEra / 4 - yearOfEra / 100)
        let mp = (5 * dayOfYear + 2) / 153
        let day = dayOfYear - (153 * mp + 2) / 5 + 1
        let month = mp + (mp < 10 ? 3 : -9)
        return (year + (month <= 2 ? 1 : 0), month, day)
    }
}
