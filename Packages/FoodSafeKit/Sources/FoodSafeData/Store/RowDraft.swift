import FoodSafeCore
import Foundation

/// What a person typed into the add or edit sheet, before Data cleans and
/// checks it (DATA-MODEL §3).
public struct RowDraft: Sendable, Equatable {
    public var ingredientId: String?
    public var name: String
    public var quantity: Decimal
    public var unit: MeasureUnit
    public var zone: StorageZone
    public var expiry: CalendarDay
    public var isEstimate: Bool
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
