import FoodSafeCore

/// Reading a stored row as the Core value that the rules see.
extension KitchenStore {
    /// The catalog's current name when the ingredient is in the content, the
    /// stored name otherwise (DATA-MODEL §2).
    func resolvedName(ingredientId: String?, storedName: String) -> String {
        guard let ingredientId, let ingredient = content.ingredient(ingredientId) else {
            return storedName
        }
        return ingredient.name
    }

    /// The Core row of a stored row, or nil when a raw value is outside its list.
    func stockRecord(_ stored: StoredRow) -> StockRecord? {
        guard let unit = MeasureUnit(rawValue: stored.unitRaw),
              let zone = StorageZone(rawValue: stored.zoneRaw)
        else { return nil }
        return StockRecord(
            row: Row(
                id: stored.id,
                ingredientId: stored.ingredientId,
                name: resolvedName(ingredientId: stored.ingredientId, storedName: stored.name),
                quantity: DecimalSupport.ratio(stored.quantityHundredths, 100),
                startingQuantity: DecimalSupport.ratio(stored.startingHundredths, 100),
                unit: unit,
                zone: zone,
                expiry: CalendarDay(dayNumber: stored.expiryDay),
                addedAt: stored.addedAt,
                isEstimate: stored.isEstimate
            ),
            notes: stored.notes
        )
    }
}
