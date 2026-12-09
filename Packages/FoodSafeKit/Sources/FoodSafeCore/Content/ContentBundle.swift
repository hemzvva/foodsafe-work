import Foundation

/// The bundled content: the catalog, the recipes, the swap clusters and the
/// factors, with their lookups built once (CORE-API §3).
public struct ContentBundle: Sendable, Equatable {
    /// The catalog, in authored order.
    public let ingredients: [Ingredient]
    /// The recipes, in authored order.
    public let recipes: [Recipe]
    /// The swap clusters, in authored order.
    public let clusters: [SwapCluster]
    public let factors: [SwapFactor]

    private let ingredientsById: [String: Ingredient]
    private let recipesById: [String: Recipe]
    private let clustersById: [String: SwapCluster]
    private let factorsByKey: [FactorKey: SwapFactor]

    public init(ingredients: [Ingredient], recipes: [Recipe], clusters: [SwapCluster], factors: [SwapFactor]) {
        self.ingredients = ingredients
        self.recipes = recipes
        self.clusters = clusters
        self.factors = factors
        var byId: [String: Ingredient] = [:]
        for ingredient in ingredients { byId[ingredient.id] = ingredient }
        ingredientsById = byId
        var recipesById: [String: Recipe] = [:]
        for recipe in recipes { recipesById[recipe.id] = recipe }
        self.recipesById = recipesById
        var clustersById: [String: SwapCluster] = [:]
        for cluster in clusters { clustersById[cluster.id] = cluster }
        self.clustersById = clustersById
        var factorsByKey: [FactorKey: SwapFactor] = [:]
        for factor in factors {
            factorsByKey[FactorKey(from: factor.fromId, unit: factor.fromUnit, to: factor.toId)] = factor
        }
        self.factorsByKey = factorsByKey
    }

    /// The catalog ingredient of an id, or nil for an unknown id.
    public func ingredient(_ id: String) -> Ingredient? {
        ingredientsById[id]
    }

    /// The recipe of an id, or nil for an unknown id.
    public func recipe(_ id: String) -> Recipe? {
        recipesById[id]
    }

    /// The members of the ingredient's cluster, authored order, itself
    /// included; nil when it is in no cluster.
    public func clusterMembers(of ingredientId: String) -> [String]? {
        guard let clusterId = ingredientsById[ingredientId]?.clusterId else { return nil }
        return clustersById[clusterId]?.memberIds
    }

    /// The content's factor from a unit of one ingredient to another (B-10).
    public func factor(from: String, unit: MeasureUnit, to: String) -> SwapFactor? {
        factorsByKey[FactorKey(from: from, unit: unit, to: to)]
    }

    /// Decodes the content and checks the invariants I-01 to I-10 and I-19.
    public static func decode(_ data: Data) throws(ContentError) -> ContentBundle {
        let bundle = try parse(data)
        try bundle.checkInvariants()
        return bundle
    }

    /// Decodes the content without the invariant checks; `unreadable` is the one error.
    static func parse(_ data: Data) throws(ContentError) -> ContentBundle {
        try ContentDecoder.bundle(from: data)
    }

    private struct FactorKey: Hashable {
        let from: String
        let unit: MeasureUnit
        let to: String
    }
}
