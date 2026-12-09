import Foundation

/// One ingredient line of a recipe, for the recipe's base servings.
public struct RecipeLine: Sendable, Equatable {
    public let ingredientId: String
    public let amount: Decimal
    public let unit: MeasureUnit
    /// An optional line is shown as missing optional, never swapped (B-08).
    public let isOptional: Bool

    public init(ingredientId: String, amount: Decimal, unit: MeasureUnit, isOptional: Bool) {
        self.ingredientId = ingredientId
        self.amount = amount
        self.unit = unit
        self.isOptional = isOptional
    }
}
