import FoodSafeCore
import Foundation

/// What a person typed into the add or edit sheet, before Data cleans and
/// checks it (DATA-MODEL §3).
public struct RowDraft: Sendable, Equatable {
    /// The catalog ingredient, or nil for a custom item.
    public var ingredientId: String?
    /// The typed name.
    public var name: String
    /// The typed quantity, in `unit`.
    public var quantity: Decimal
    /// The unit of the quantity.
    public var unit: MeasureUnit
    /// Where the item is kept.
    public var zone: StorageZone
    /// The expiry day.
    public var expiry: CalendarDay
    /// Whether the expiry is only an estimate (B-19).
    public var isEstimate: Bool
    /// The typed note.
    public var notes: String

    public init(
        ingredientId: String?,
        name: String,
        quantity: Decimal,
        unit: MeasureUnit,
        zone: StorageZone,
        expiry: CalendarDay,
        isEstimate: Bool,
        notes: String
    ) {
        self.ingredientId = ingredientId
        self.name = name
        self.quantity = quantity
        self.unit = unit
        self.zone = zone
        self.expiry = expiry
        self.isEstimate = isEstimate
        self.notes = notes
    }

    /// The draft of a picker row from a catalog ingredient: the defaults of
    /// B-19, built by `StarterList` so that they have one source.
    public static func catalogDefaults(_ ingredient: Ingredient, today: CalendarDay) -> RowDraft {
        let row = StarterList.row(for: ingredient, today: today, id: "", addedAt: 0)
        return RowDraft(
            ingredientId: ingredient.id,
            name: row.name,
            quantity: row.quantity,
            unit: row.unit,
            zone: row.zone,
            expiry: row.expiry,
            isEstimate: row.isEstimate,
            notes: ""
        )
    }
}
