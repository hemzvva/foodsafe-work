import Foundation

/// B-07: is a line available in the kitchen?
public enum Availability {
    /// The rows of the ingredient that are not expired (a row that expires
    /// today counts).
    public static func rows(of ingredientId: String, in rows: [Row], today: CalendarDay) -> [Row] {
        rows.filter { row in
            row.ingredientId == ingredientId && Expiry.daysLeft(expiry: row.expiry, today: today) >= 0
        }
    }

    /// Whether the kitchen holds the amount of the ingredient.
    ///
    /// A row of another unit kind makes it available whatever the amounts
    /// (a count cannot be compared with a weight); otherwise the quantities are
    /// summed in the line's unit and compared with the written amount (B-05).
    public static func isAvailable(
        ingredientId: String,
        amount: Decimal,
        unit: MeasureUnit,
        rows: [Row],
        today: CalendarDay
    ) -> Bool {
        let own = Self.rows(of: ingredientId, in: rows, today: today)
        guard !own.isEmpty else { return false }
        if own.contains(where: { $0.unit.kind != unit.kind }) { return true }
        var stock = Decimal(0)
        for row in own {
            // Every row has the line's kind here, so the conversion cannot fail.
            if let converted = Amounts.convert(row.quantity, from: row.unit, to: unit) {
                stock += converted
            }
        }
        return stock >= Amounts.displayed(amount, unit: unit)
    }
}
