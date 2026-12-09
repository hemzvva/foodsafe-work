import Foundation

/// An amount with its unit.
public struct Quantity: Sendable, Equatable {
    public let amount: Decimal
    public let unit: MeasureUnit

    public init(amount: Decimal, unit: MeasureUnit) {
        self.amount = amount
        self.unit = unit
    }
}

/// B-10: the amount of a swap member that stands in for a line.
public enum Substitution {
    /// The substitute amount, as one expression: line amount × servings × factor ÷ base,
    /// multiplied first and divided last; nil when the kinds differ and there is no factor.
    public static func amount(
        of line: RecipeLine,
        servings: Int,
        base: Int,
        substituteId: String,
        content: ContentBundle
    ) -> Quantity? {
        let baseServings = Decimal(max(base, 1))
        if line.unit.kind == content.ingredient(substituteId)?.defaultUnit.kind {
            return Quantity(amount: line.amount * Decimal(servings) / baseServings, unit: line.unit)
        }
        guard let factor = content.factor(from: line.ingredientId, unit: line.unit, to: substituteId) else {
            return nil
        }
        return Quantity(
            amount: line.amount * Decimal(servings) * factor.amountPerFromUnit / baseServings,
            unit: factor.toUnit
        )
    }
}
