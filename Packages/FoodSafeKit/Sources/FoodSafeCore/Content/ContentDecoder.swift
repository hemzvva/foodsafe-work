import Foundation

/// Reads the content JSON into a `ContentBundle`, without the invariant checks.
///
/// The shapes are the four arrays of CORE-API §3; a field that is missing,
/// mistyped or outside its enum list makes the whole file `unreadable`.
enum ContentDecoder {
    static func bundle(from data: Data) throws(ContentError) -> ContentBundle {
        let raw: RawContent
        do {
            raw = try JSONDecoder().decode(RawContent.self, from: data)
        } catch {
            throw ContentError.unreadable("content")
        }
        var ingredients: [Ingredient] = []
        for item in raw.catalog {
            let place = "catalog/\(item.id)"
            guard let quantity = DecimalSupport.parseDecimal(item.defaultQuantity) else {
                throw ContentError.unreadable("\(place)/defaultQuantity")
            }
            ingredients.append(Ingredient(
                id: item.id,
                name: item.name,
                category: try checked(item.category, as: IngredientCategory.self, place: place),
                defaultUnit: try checked(item.defaultUnit, as: MeasureUnit.self, place: place),
                defaultZone: try checked(item.defaultZone, as: StorageZone.self, place: place),
                typicalShelfDays: item.typicalShelfDays,
                artId: item.artId,
                clusterId: item.clusterId,
                defaultQuantity: quantity,
                isStarter: item.starter,
                aliases: item.aliases
            ))
        }
        var recipes: [Recipe] = []
        for item in raw.recipes {
            var lines: [RecipeLine] = []
            for line in item.ingredients {
                let place = "recipes/\(item.id)/ingredients/\(line.ingredientId)"
                guard let amount = DecimalSupport.parseDecimal(line.amount) else {
                    throw ContentError.unreadable(place)
                }
                lines.append(RecipeLine(
                    ingredientId: line.ingredientId,
                    amount: amount,
                    unit: try checked(line.unit, as: MeasureUnit.self, place: place),
                    isOptional: line.isOptional
                ))
            }
            let steps = item.steps.map { step in
                RecipeStep(
                    title: step.title,
                    instruction: step.instruction,
                    pictureId: step.pictureId,
                    ingredientIds: step.ingredientIds,
                    timerSeconds: step.timerSeconds
                )
            }
            recipes.append(Recipe(
                id: item.id,
                title: item.title,
                heroArtId: item.heroArtId,
                totalMinutes: item.totalMinutes,
                baseServings: item.baseServings,
                lines: lines,
                steps: steps
            ))
        }
        let clusters = raw.swapClusters.map { cluster in
            SwapCluster(id: cluster.id, memberIds: cluster.memberIds, reasons: cluster.reasons)
        }
        var factors: [SwapFactor] = []
        for factor in raw.swapFactors {
            let place = "swapFactors/\(factor.fromId)/\(factor.toId)"
            guard let amount = DecimalSupport.parseDecimal(factor.toAmountPerFromUnit) else {
                throw ContentError.unreadable(place)
            }
            factors.append(SwapFactor(
                fromId: factor.fromId,
                fromUnit: try checked(factor.fromUnit, as: MeasureUnit.self, place: place),
                toId: factor.toId,
                toUnit: try checked(factor.toUnit, as: MeasureUnit.self, place: place),
                amountPerFromUnit: amount
            ))
        }
        return ContentBundle(ingredients: ingredients, recipes: recipes, clusters: clusters, factors: factors)
    }

    private static func checked<T: RawRepresentable>(
        _ text: String,
        as type: T.Type,
        place: String
    ) throws(ContentError) -> T where T.RawValue == String {
        guard let value = T(rawValue: text) else { throw ContentError.unreadable(place) }
        return value
    }

    // MARK: - The JSON shapes

    private struct RawContent: Decodable {
        let catalog: [RawIngredient]
        let recipes: [RawRecipe]
        let swapClusters: [RawCluster]
        let swapFactors: [RawFactor]
    }

    private struct RawIngredient: Decodable {
        let id: String
        let name: String
        let category: String
        let defaultUnit: String
        let defaultZone: String
        let typicalShelfDays: Int
        let artId: String
        let clusterId: String?
        let defaultQuantity: String
        let starter: Bool
        let aliases: [String]
    }

    private struct RawRecipe: Decodable {
        let id: String
        let title: String
        let heroArtId: String
        let totalMinutes: Int
        let baseServings: Int
        let ingredients: [RawLine]
        let steps: [RawStep]
    }

    private struct RawLine: Decodable {
        let ingredientId: String
        let amount: String
        let unit: String
        let isOptional: Bool
    }

    private struct RawStep: Decodable {
        let title: String
        let instruction: String
        let pictureId: String
        let ingredientIds: [String]
        let timerSeconds: Int?
    }

    private struct RawCluster: Decodable {
        let id: String
        let memberIds: [String]
        let reasons: [String]
    }

    private struct RawFactor: Decodable {
        let fromId: String
        let fromUnit: String
        let toId: String
        let toUnit: String
        let toAmountPerFromUnit: String
    }
}
