import FoodSafeCore
import Foundation

/// Small content bundles for the Data tests, built by hand so that a test can
/// change one name or drop one ingredient.
enum TestContent {
    static func ingredient(
        _ id: String,
        name: String? = nil,
        unit: MeasureUnit = .g,
        zone: StorageZone = .pantry,
        shelf: Int = 10,
        quantity: Decimal = 1
    ) -> Ingredient {
        Ingredient(
            id: id,
            name: name ?? id,
            category: .others,
            defaultUnit: unit,
            defaultZone: zone,
            typicalShelfDays: shelf,
            artId: "food.\(id)",
            clusterId: nil,
            defaultQuantity: quantity,
            isStarter: true,
            aliases: []
        )
    }

    static func recipe(_ id: String, steps: Int = 3, lineIds: [String] = ["tomato"]) -> Recipe {
        let lines = lineIds.map { RecipeLine(ingredientId: $0, amount: 1, unit: .g, isOptional: false) }
        let steps = (1...steps).map {
            RecipeStep(
                title: "Step \($0)",
                instruction: "Do \($0)",
                pictureId: "step.\($0)",
                ingredientIds: [],
                timerSeconds: nil
            )
        }
        return Recipe(
            id: id,
            title: "Recipe \(id)",
            heroArtId: "hero.\(id)",
            totalMinutes: 10,
            baseServings: 2,
            lines: lines,
            steps: steps
        )
    }

    static func bundle(ingredients: [Ingredient], recipes: [Recipe]) -> ContentBundle {
        ContentBundle(ingredients: ingredients, recipes: recipes, clusters: [], factors: [])
    }

    static let standard = bundle(
        ingredients: [
            ingredient("tomato", unit: .g, zone: .pantry, shelf: 5, quantity: 3),
            ingredient("pasta", unit: .g, zone: .pantry, shelf: 300, quantity: 250),
            ingredient("egg", unit: .pcs, zone: .fridge, shelf: 14, quantity: 2),
            ingredient("salt", unit: .g, zone: .pantry, shelf: 999, quantity: 1),
        ],
        recipes: [
            recipe("tomato-pasta", steps: 3, lineIds: ["tomato", "pasta"]),
            recipe("omelette", steps: 2, lineIds: ["egg"]),
        ]
    )
}
