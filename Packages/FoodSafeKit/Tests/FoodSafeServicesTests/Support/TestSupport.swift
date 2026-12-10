import FoodSafeCore
import FoodSafeData
import Foundation
import SwiftData

/// Small content for the Services tests, built by hand.
enum TestContent {
    static func ingredient(_ id: String, name: String? = nil) -> Ingredient {
        Ingredient(
            id: id,
            name: name ?? id,
            category: .others,
            defaultUnit: .g,
            defaultZone: .pantry,
            typicalShelfDays: 10,
            artId: "food.\(id)",
            clusterId: nil,
            defaultQuantity: 1,
            isStarter: false,
            aliases: []
        )
    }

    static func step(_ title: String, timer: Int? = nil) -> RecipeStep {
        RecipeStep(
            title: title,
            instruction: "Do \(title).",
            pictureId: "step.test",
            ingredientIds: [],
            timerSeconds: timer
        )
    }

    static func recipe(_ id: String, title: String, steps: [RecipeStep]) -> Recipe {
        Recipe(
            id: id,
            title: title,
            heroArtId: "hero.\(id)",
            totalMinutes: 15,
            baseServings: 3,
            lines: [RecipeLine(ingredientId: "pasta", amount: 1, unit: .g, isOptional: false)],
            steps: steps
        )
    }

    /// Tomato Pasta with seven steps (step 2 is the timer step, step 5 is
    /// `Sauté`) and Lentil Soup with four (step 2 is `Sauté`).
    static let standard = ContentBundle(
        ingredients: [ingredient("pasta")],
        recipes: [
            recipe("tomato-pasta", title: "Tomato Pasta", steps: [
                step("Prep the ingredients"),
                step("Cook the pasta", timer: 480),
                step("Warm the oil"),
                step("Cook the garlic"),
                step("Sauté"),
                step("Toss together"),
                step("Season and serve"),
            ]),
            recipe("lentil-soup", title: "Lentil Soup", steps: [
                step("Prep vegetables"),
                step("Sauté", timer: 300),
                step("Add lentils & broth", timer: 1500),
                step("Season"),
            ]),
        ],
        clusters: [],
        factors: []
    )
}

/// A counting id maker, so no test depends on a random UUID.
@MainActor
final class IdBox {
    private(set) var count = 0

    func next() -> String {
        count += 1
        let digits = String(count)
        let suffix = String(repeating: "0", count: max(0, 12 - digits.count)) + digits
        return "00000000-0000-4000-8000-\(suffix)"
    }
}

/// A fresh folder for a test that writes files, named by the test so no
/// random number is read.
func temporaryFolder(_ name: String) throws -> URL {
    let url = FileManager.default.temporaryDirectory
        .appending(path: "FoodSafeServicesTests", directoryHint: .isDirectory)
        .appending(path: name, directoryHint: .isDirectory)
    if FileManager.default.fileExists(atPath: url.path) {
        try FileManager.default.removeItem(at: url)
    }
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
}

/// An in-memory store for the Services tests.
@MainActor
func makeStore(
    content: ContentBundle = TestContent.standard,
    sink: @escaping KitchenStore.EventSink = { _, _ in },
    ids: IdBox = IdBox()
) throws -> KitchenStore {
    try KitchenStore.open(
        content: content,
        sink: sink,
        makeId: { ids.next() },
        commit: { try $0.save() },
        makeContainer: {
            try ModelContainer(
                for: Schema(versionedSchema: FoodSafeSchemaV1.self),
                migrationPlan: FoodSafeMigrationPlan.self,
                configurations: ModelConfiguration(
                    "FoodSafeServicesTests",
                    isStoredInMemoryOnly: true,
                    groupContainer: .none
                )
            )
        }
    )
}

/// A Core row for the tests that need one, with a fixed id.
func testRow(_ name: String, expiry: CalendarDay) -> Row {
    Row(
        id: "00000000-0000-4000-8000-000000000001",
        ingredientId: nil,
        name: name,
        quantity: 1,
        startingQuantity: 1,
        unit: .g,
        zone: .fridge,
        expiry: expiry,
        addedAt: 0,
        isEstimate: false
    )
}

/// 2026-04-18, the fixed day of the kit.
let testDay = CalendarDay(dayNumber: 20_561)
