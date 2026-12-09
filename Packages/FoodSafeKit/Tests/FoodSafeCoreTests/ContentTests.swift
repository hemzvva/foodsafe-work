import Foundation
import Testing
@testable import FoodSafeCore

/// `ContentBundle.decode` accepts `c1.json`, and each invariant I-01 to I-10 and I-19 fails on one
/// changed place with its own error (CORE-API §3.1, §6).
@Suite("Content")
struct ContentTests {
    @Test("Content c1 decodes and its lookups work")
    func catalog() throws {
        let content = try Fixtures.content()
        #expect(content.ingredients.count == 21)
        #expect(content.recipes.count == 4)
        #expect(content.clusters.count == 1)
        #expect(content.ingredient("tomato")?.name == "Tomatoes")
        #expect(content.ingredient("nope") == nil)
        #expect(content.recipe("tomato-pasta")?.baseServings == 3)
        #expect(content.recipe("nope") == nil)
        #expect(content.clusterMembers(of: "chicken") == ["chicken", "lentil"])
        #expect(content.clusterMembers(of: "tomato") == nil)
    }

    @Test("Content each broken invariant gives its own error")
    func invariants() throws {
        let base = try Fixtures.json("c1")

        func code(_ content: JSONValue) -> String? {
            guard let data = try? JSONEncoder().encode(content) else { return nil }
            return codeOf(data)
        }

        var changed = base
        changed["catalog"]?[0]?["id"] = .string("Tomato")
        #expect(code(changed) == "badId")

        changed = base
        changed["catalog"]?[0]?["name"] = .string(" ")
        #expect(code(changed) == "badIngredient")

        changed = base
        changed["recipes"]?[0]?["ingredients"]?[0]?["amount"] = .string("0")
        #expect(code(changed) == "badLine")

        changed = base
        changed["recipes"]?[0]?["baseServings"] = .int(0)
        #expect(code(changed) == "badRecipe")

        changed = base
        changed["recipes"]?[0]?["steps"]?[0]?["ingredientIds"] = .array([.string("chicken")])
        #expect(code(changed) == "badStep")

        changed = base
        changed["catalog"]?[0]?["artId"] = .string("nodot")
        #expect(code(changed) == "badArtId")

        changed = base
        changed["swapClusters"]?[0]?["reasons"] = .array([.string("one")])
        #expect(code(changed) == "badCluster")

        changed = base
        changed["catalog"]?[8]?["clusterId"] = .null
        #expect(code(changed) == "badCluster")

        changed = base
        changed["swapFactors"] = .array([.object([
            "fromId": .string("chicken"),
            "fromUnit": .string("g"),
            "toId": .string("lentil"),
            "toUnit": .string("g"),
            "toAmountPerFromUnit": .string("0"),
        ])])
        #expect(code(changed) == "badFactor")

        changed = base
        changed["recipes"]?[1]?["ingredients"]?[0]?["unit"] = .string("ml")
        #expect(code(changed) == "missingFactor")

        changed = base
        changed["recipes"]?[0]?["steps"]?[1]?["timerSeconds"] = .int(3601)
        #expect(code(changed) == "badTimer")
    }

    @Test("Content unreadable text, a missing field and a refused decimal")
    func unreadable() throws {
        #expect(codeOf(Data("not json".utf8)) == "unreadable")

        var changed = try Fixtures.json("c1")
        changed["recipes"]?[0]?["title"] = nil
        #expect(codeOf(try JSONEncoder().encode(changed)) == "unreadable")

        changed = try Fixtures.json("c1")
        changed["recipes"]?[0]?["ingredients"]?[0]?["amount"] = .string("1e3")
        #expect(codeOf(try JSONEncoder().encode(changed)) == "unreadable")
    }

    @Test("Content the five inline contents: three decode, two fail with missingFactor and parse")
    func inlineContents() throws {
        var unique: [JSONValue] = []
        for rule in ["B-08", "B-10", "B-16"] {
            for vector in try Fixtures.vectors(of: rule) {
                guard let inline = vector.input["content"], !unique.contains(inline) else { continue }
                unique.append(inline)
            }
        }
        #expect(unique.count == 5)
        var decoded = 0
        var missing = 0
        for inline in unique {
            let data = try JSONEncoder().encode(inline)
            do {
                _ = try ContentBundle.decode(data)
                decoded += 1
            } catch {
                #expect(error.code == "missingFactor")
                missing += 1
                _ = try ContentBundle.parse(data)
            }
        }
        #expect(decoded == 3)
        #expect(missing == 2)
    }

    @Test("Content the error code is the case name")
    func codes() {        #expect(ContentError.unreadable("x").code == "unreadable")
        #expect(ContentError.badId("x").code == "badId")
        #expect(ContentError.badIngredient("x").code == "badIngredient")
        #expect(ContentError.badLine("x").code == "badLine")
        #expect(ContentError.badRecipe("x").code == "badRecipe")
        #expect(ContentError.badStep("x").code == "badStep")
        #expect(ContentError.badArtId("x").code == "badArtId")
        #expect(ContentError.badCluster("x").code == "badCluster")
        #expect(ContentError.badFactor("x").code == "badFactor")
        #expect(ContentError.missingFactor("x").code == "missingFactor")
        #expect(ContentError.badTimer("x").code == "badTimer")
    }
}

/// The code of what decoding the data throws, or nil when it decodes.
private func codeOf(_ data: Data) -> String? {
    do {
        _ = try ContentBundle.decode(data)
        return nil
    } catch {
        return error.code
    }
}
