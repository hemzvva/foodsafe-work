import Foundation

/// B-24: the plus and minus controls of an amount.
public enum StepperRules {
    private static let tenth = Decimal(1) / Decimal(10)
    private static let half = Decimal(1) / Decimal(2)

    /// One step up: 10 for g and ml at 10 or more (else 1), 0.1 for L, 0.5 for pcs and cloves.
    public static func up(_ value: Decimal, unit: MeasureUnit) -> Decimal {
        switch unit {
        case .g, .ml: return value + (value >= 10 ? 10 : 1)
        case .l: return DecimalSupport.roundHalfUp(value + tenth, scale: 2)
        case .pcs, .cloves: return DecimalSupport.roundHalfUp(value + half, scale: 2)
        }
    }

    /// One step down, or nil where there is no step (the control is disabled).
    public static func down(_ value: Decimal, unit: MeasureUnit) -> Decimal? {
        switch unit {
        case .g, .ml:
            if value > 10 { return value - 10 }
            return value > 1 ? value - 1 : nil
        case .l:
            let next = DecimalSupport.roundHalfUp(value - tenth, scale: 2)
            return next >= tenth ? next : nil
        case .pcs, .cloves:
            let next = DecimalSupport.roundHalfUp(value - half, scale: 2)
            return next >= half ? next : nil
        }
    }
}
