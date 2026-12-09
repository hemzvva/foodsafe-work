import Foundation

/// The one place where a text becomes a decimal, where a decimal is rounded,
/// and where a decimal becomes an integer (C-3, C-4, C-5).
public enum DecimalSupport {
    /// Reads digits, or digits, a point and one to six digits (C-4).
    ///
    /// The shape is checked first, so `1e3`, `-1`, ` 1` and `1,5` are refused
    /// whatever `Decimal` would do with them.
    public static func parseDecimal(_ text: String) -> Decimal? {
        let scalars = Array(text.unicodeScalars)
        guard !scalars.isEmpty else { return nil }
        var index = 0
        while index < scalars.count, isDigit(scalars[index]) { index += 1 }
        guard index > 0 else { return nil }
        if index < scalars.count {
            guard scalars[index] == "." else { return nil }
            index += 1
            let fractionStart = index
            while index < scalars.count, isDigit(scalars[index]) { index += 1 }
            let fraction = index - fractionStart
            guard fraction >= 1, fraction <= 6, index == scalars.count else { return nil }
        }
        return Decimal(string: text, locale: Locale(identifier: "en_US_POSIX"))
    }

    /// Rounds half up (a tie goes up), with the scale clamped to 0...6 (C-3).
    public static func roundHalfUp(_ value: Decimal, scale: Int) -> Decimal {
        let clamped = min(max(scale, 0), 6)
        var input = value
        var result = Decimal()
        NSDecimalRound(&result, &input, clamped, .plain)
        return result
    }

    /// The rounded value times 10^scale, as an integer, or nil beyond ±10^15 (C-5).
    public static func scaledInt(_ value: Decimal, scale: Int) -> Int? {
        let clamped = min(max(scale, 0), 6)
        var factor = Decimal(1)
        for _ in 0..<clamped { factor *= 10 }
        let scaled = roundHalfUp(value, scale: clamped) * factor
        let limit = Decimal(1_000_000_000_000_000)
        guard scaled <= limit, scaled >= -limit else { return nil }
        return NSDecimalNumber(decimal: scaled).intValue
    }

    /// The quotient as a decimal, or 0 when the denominator is 0.
    public static func ratio(_ numerator: Int, _ denominator: Int) -> Decimal {
        guard denominator != 0 else { return 0 }
        return Decimal(numerator) / Decimal(denominator)
    }

    private static func isDigit(_ scalar: Unicode.Scalar) -> Bool {
        ("0"..."9").contains(scalar)
    }
}
