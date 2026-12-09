import Foundation

/// B-04, B-05 and B-06: scaling a line, writing an amount, and comparing and
/// converting units.
public enum Amounts {
    /// B-04: amount × servings ÷ base, multiplied first and divided last; a
    /// base below 1 is read as 1.
    public static func scaled(_ amount: Decimal, servings: Int, base: Int) -> Decimal {
        amount * Decimal(servings) / Decimal(max(base, 1))
    }

    /// B-05: the number alone, by unit.
    public static func numberText(_ value: Decimal, unit: MeasureUnit) -> String {
        let value = max(value, 0)
        switch unit {
        case .g, .ml:
            if value >= 10 { return integerText(DecimalSupport.scaledInt(value, scale: 0)) }
            return fractionText(DecimalSupport.scaledInt(value, scale: 1), scale: 1)
        case .l:
            return fractionText(DecimalSupport.scaledInt(value, scale: 2), scale: 2)
        case .pcs, .cloves:
            let halves = DecimalSupport.scaledInt(value * 2, scale: 0) ?? 0
            let whole = halves / 2
            return halves % 2 == 0 ? "\(whole)" : "\(whole).5"
        }
    }

    /// B-05: the number and the unit, `300 g`; exactly one clove is `1 clove`.
    public static func amountText(_ value: Decimal, unit: MeasureUnit) -> String {
        let number = numberText(value, unit: unit)
        let unitText = unit == .cloves && number == "1" ? "clove" : unit.rawValue
        return "\(number) \(unitText)"
    }

    /// B-05: the number that the text states, as a number.
    public static func displayed(_ value: Decimal, unit: MeasureUnit) -> Decimal {
        let value = max(value, 0)
        switch unit {
        case .g, .ml:
            if value >= 10 { return Decimal(DecimalSupport.scaledInt(value, scale: 0) ?? 0) }
            return Decimal(DecimalSupport.scaledInt(value, scale: 1) ?? 0) / 10
        case .l:
            return Decimal(DecimalSupport.scaledInt(value, scale: 2) ?? 0) / 100
        case .pcs, .cloves:
            return Decimal(DecimalSupport.scaledInt(value * 2, scale: 0) ?? 0) / 2
        }
    }

    /// B-06: two units of the same kind compare.
    public static func isComparable(_ a: MeasureUnit, _ b: MeasureUnit) -> Bool {
        a.kind == b.kind
    }

    /// B-06: a quantity in another unit of the same kind; nil for unlike kinds.
    public static func convert(_ quantity: Decimal, from: MeasureUnit, to: MeasureUnit) -> Decimal? {
        guard isComparable(from, to) else { return nil }
        return quantity * from.toBase / to.toBase
    }

    // MARK: - Text from integers (C-5)

    private static func integerText(_ value: Int?) -> String {
        value.map { "\($0)" } ?? "0"
    }

    /// Writes a value read as `scaledInt(_:scale:)` with exactly `scale`
    /// fraction digits, then drops trailing zeros and the point.
    private static func fractionText(_ value: Int?, scale: Int) -> String {
        guard let value else { return "0" }
        var digits = "\(abs(value))"
        while digits.count <= scale { digits = "0" + digits }
        let whole = String(digits.dropLast(scale))
        var fraction = String(digits.suffix(scale))
        while fraction.hasSuffix("0") { fraction.removeLast() }
        return fraction.isEmpty ? whole : "\(whole).\(fraction)"
    }
}
