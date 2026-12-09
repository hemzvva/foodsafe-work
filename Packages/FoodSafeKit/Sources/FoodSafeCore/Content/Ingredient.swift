import Foundation

/// One catalog ingredient, decoded from `catalog[]` of the content bundle.
public struct Ingredient: Sendable, Equatable {
    public let id: String
    public let name: String
    public let category: IngredientCategory
    public let defaultUnit: MeasureUnit
    public let defaultZone: StorageZone
    public let typicalShelfDays: Int
    public let artId: String
    /// nil when the ingredient is in no swap cluster.
    public let clusterId: String?
    public let defaultQuantity: Decimal
    public let isStarter: Bool
    public let aliases: [String]

    public init(
        id: String,
        name: String,
        category: IngredientCategory,
        defaultUnit: MeasureUnit,
        defaultZone: StorageZone,
        typicalShelfDays: Int,
        artId: String,
        clusterId: String?,
        defaultQuantity: Decimal,
        isStarter: Bool,
        aliases: [String]
    ) {
        self.id = id
        self.name = name
        self.category = category
        self.defaultUnit = defaultUnit
        self.defaultZone = defaultZone
        self.typicalShelfDays = typicalShelfDays
        self.artId = artId
        self.clusterId = clusterId
        self.defaultQuantity = defaultQuantity
        self.isStarter = isStarter
        self.aliases = aliases
    }
}
