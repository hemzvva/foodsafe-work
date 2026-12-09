import Foundation

/// One stock entry as the rules see it (CORE-API §2.5).
///
/// The stored record has more fields (notes, for one) that no rule reads;
/// `01-PRODUCT/DATA-MODEL.md` defines it. A row whose ingredient is no longer
/// in the catalog stays a normal row: no rule looks an ingredient up through a
/// row.
public struct Row: Sendable, Equatable, Identifiable {
    /// Lower-case text; Data writes UUID strings in lower case.
    public let id: String
    /// nil for a custom item.
    public let ingredientId: String?
    /// The catalog name of the ingredient, or the custom name; Data resolves it.
    public let name: String
    public let quantity: Decimal
    public let startingQuantity: Decimal
    public let unit: MeasureUnit
    public let zone: StorageZone
    public let expiry: CalendarDay
    /// Epoch seconds, UTC; only the order of two rows uses it.
    public let addedAt: Int
    public let isEstimate: Bool

    public init(
        id: String,
        ingredientId: String?,
        name: String,
        quantity: Decimal,
        startingQuantity: Decimal,
        unit: MeasureUnit,
        zone: StorageZone,
        expiry: CalendarDay,
        addedAt: Int,
        isEstimate: Bool
    ) {
        self.id = id
        self.ingredientId = ingredientId
        self.name = name
        self.quantity = quantity
        self.startingQuantity = startingQuantity
        self.unit = unit
        self.zone = zone
        self.expiry = expiry
        self.addedAt = addedAt
        self.isEstimate = isEstimate
    }
}
