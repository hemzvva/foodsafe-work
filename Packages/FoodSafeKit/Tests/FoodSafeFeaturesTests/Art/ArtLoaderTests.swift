import Foundation
import Testing
import FoodSafeCore
import FoodSafeFeatures

/// The art loader against the real art folder of the kit: every art id of the
/// content, the manifest and the pending list resolves, and a pending id
/// resolves to its fallback instead of a blank (`ART-README.md` §3 rule 1).
@Suite("Art loading")
struct ArtLoaderTests {
    private let artRoot = KitFiles.url("assets/art")

    private func content() throws -> ContentBundle {
        try ContentBundle.decode(KitFiles.data("04-CONTENT/content.json"))
    }

    private func object(_ path: String) throws -> [String: Any] {
        let data = try KitFiles.data(path)
        return try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    @Test("ART every ingredient and recipe art id of the content resolves")
    func contentIDs() throws {
        let content = try content()
        for ingredient in content.ingredients {
            let resolution = ArtLoader.resolve(
                .ingredient(id: ingredient.id, category: ingredient.category), artRoot: artRoot
            )
            #expect(!resolution.isMissing, "\(ingredient.artId)")
        }
        for recipe in content.recipes {
            let line = try #require(recipe.lines.first)
            let category = try #require(content.ingredient(line.ingredientId)?.category)
            let dish = ArtLoader.resolve(
                .dish(recipeId: recipe.id, mainCategory: category), artRoot: artRoot
            )
            #expect(!dish.isMissing, "\(recipe.heroArtId)")
            for step in recipe.steps {
                let scene = ArtID(step.pictureId)
                let resolution = ArtLoader.resolve(
                    .scene(
                        sceneId: scene.name,
                        recipeArtId: ArtID(recipe.heroArtId),
                        category: category
                    ),
                    artRoot: artRoot
                )
                #expect(!resolution.isMissing, "\(step.pictureId)")
            }
        }
    }

    @Test("ART every file of the manifest resolves")
    func manifestIDs() throws {
        let root = try object("assets/art/art-manifest.json")
        let items = try #require(root["items"] as? [[String: Any]])
        #expect(items.count == 93)
        for item in items {
            let kind = try #require(item["kind"] as? String)
            let id = try #require(item["id"] as? String)
            let art = ArtID("\(kind).\(id)")
            let resolution = ArtLoader.resolve(.raw(art), artRoot: artRoot)
            #expect(!resolution.isMissing, "\(art.rawValue)")
        }
    }

    @Test("ART every pending id resolves to its fallback")
    func pendingIDs() throws {
        let pending = try object("04-CONTENT/art-pending.json")
        let content = try content()
        let dishIds = try #require(pending["dish"] as? [String])
        #expect(!dishIds.isEmpty)
        for id in dishIds {
            let recipe = try #require(content.recipe(id))
            let line = try #require(recipe.lines.first)
            let category = try #require(content.ingredient(line.ingredientId)?.category)
            let resolution = ArtLoader.resolve(
                .dish(recipeId: id, mainCategory: category), artRoot: artRoot
            )
            #expect(resolution.isFallback, "\(id)")
            #expect(!resolution.isMissing, "\(id)")
        }
        let sceneIds = try #require(pending["scene"] as? [String])
        let recipe = try #require(content.recipes.first)
        let line = try #require(recipe.lines.first)
        let category = try #require(content.ingredient(line.ingredientId)?.category)
        for id in sceneIds {
            let resolution = ArtLoader.resolve(
                .scene(sceneId: id, recipeArtId: ArtID(recipe.heroArtId), category: category),
                artRoot: artRoot
            )
            #expect(!resolution.isMissing, "\(id)")
        }
    }

    @Test("ART an unknown id is reported missing and never crashes")
    func unknown() {
        let resolution = ArtLoader.resolve(.raw(ArtID("ingredient.not-in-the-bundle")), artRoot: artRoot)
        #expect(resolution.isMissing)
        #expect(resolution.path == nil)
        #expect(ArtLoader.resolve(.raw(ArtID("ingredient.tomato")), artRoot: nil).isMissing)
    }

    @Test("ART a custom item uses ing-jar and an own id has no file of its own")
    func customItem() {
        let resolution = ArtLoader.resolve(.customIngredient, artRoot: artRoot)
        #expect(!resolution.isMissing)
        #expect(resolution.used == ArtID("ingredient.jar"))
    }
}
