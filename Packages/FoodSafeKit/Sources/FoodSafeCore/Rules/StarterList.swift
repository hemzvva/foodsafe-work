/// B-19 and B-20: the row that the starter list writes.
public enum StarterList {
    /// One row from the catalog: the default quantity as both quantities, the
    /// default unit and zone, an expiry of today plus the shelf life, as an estimate.
    public static func row(for ingredient: Ingredient, today: CalendarDay, id: String, addedAt: Int) -> Row {
        Row(
            id: id,
            ingredientId: ingredient.id,
            name: ingredient.name,
            quantity: ingredient.defaultQuantity,
            startingQuantity: ingredient.defaultQuantity,
            unit: ingredient.defaultUnit,
            zone: ingredient.defaultZone,
            expiry: today.adding(days: ingredient.typicalShelfDays),
            addedAt: addedAt,
            isEstimate: true
        )
    }
}
