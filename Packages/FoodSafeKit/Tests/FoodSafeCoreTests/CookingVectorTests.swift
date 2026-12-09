import Foundation
import Testing
@testable import FoodSafeCore

/// B-08, B-09, B-10, B-16, B-21 and B-23 against the vectors.
@Suite("B-08, B-09, B-10, B-16, B-21, B-23 cooking")
struct CookingVectorTests {
    @Test("B-08 matching a recipe", arguments: try Fixtures.vectors(of: "B-08"))
    func b08(_ vector: Vector) throws {
        let content = try Fixtures.content(of: vector)
        let recipeId = try vector.string("recipeId")
        let recipe = try #require(content.recipe(recipeId))
        let rows: [Row]
        if let kitchen = try vector.optionalText("kitchen") {
            rows = try Fixtures.kitchen(kitchen, content: content)
        } else {
            rows = try Fixtures.rows(try vector.array("rows"), content: content)
        }
        let match = Matching.match(
            recipe,
            servings: try vector.int("servings"),
            rows: rows,
            content: content,
            today: try vector.day("today")
        )
        #expect(VectorText.matchText(match, content: content) == vector.expected, "\(vector.label)")
    }

    @Test("B-09 order and tabs", arguments: try Fixtures.vectors(of: "B-09"))
    func b09(_ vector: Vector) throws {
        switch try vector.string("kind") {
        case "kitchen", "inline":
            let content = try Fixtures.content(of: vector)
            let rows: [Row]
            if let kitchen = try vector.optionalText("kitchen") {
                rows = try Fixtures.kitchen(kitchen, content: content)
            } else {
                rows = try Fixtures.rows(try vector.array("rows"), content: content)
            }
            let matches = Matching.suggestions(
                content: content,
                rows: rows,
                today: try vector.day("today"),
                servings: [:]
            )
            let want = try vector.expectedTexts()
            #expect(matches.map(\.recipe.id) == want, "\(vector.label)")
        case "tierTitles":
            let list = MatchTier.allCases.map { tier in
                JSONValue.object(["tier": .string(tier.rawValue), "title": .string(Matching.tierTitle(tier))])
            }
            #expect(JSONValue.array(list) == vector.expected, "\(vector.label)")
        case "tierTab":
            let tierText = try vector.string("tier")
            let tier = try #require(MatchTier(rawValue: tierText))
            let got = Matching.tierTabText(tier, count: try vector.int("count"))
            let want = try vector.expected.string()
            #expect(got == want, "\(vector.label)")
        default:
            Issue.record("unknown kind \(vector.label)")
        }
    }

    @Test("B-10 substitute amount", arguments: try Fixtures.vectors(of: "B-10"))
    func b10(_ vector: Vector) throws {
        let content = try Fixtures.content(of: vector)
        let line = RecipeLine(
            ingredientId: try vector.string("fromIngredientId"),
            amount: try vector.decimal("amount"),
            unit: try vector.unit("fromUnit"),
            isOptional: false
        )
        let got = Substitution.amount(
            of: line,
            servings: 1,
            base: 1,
            substituteId: try vector.string("substituteId"),
            content: content
        )
        if vector.expected.isNull {
            #expect(got == nil, "\(vector.label)")
        } else {
            let amount = try vector.expected.required("amount").decimalText()
            let unit = try vector.expected.required("unit").unit()
            #expect(got == Quantity(amount: amount, unit: unit), "\(vector.label)")
        }
    }

    @Test("B-16 cook and deduct", arguments: try Fixtures.vectors(of: "B-16"))
    func b16(_ vector: Vector) throws {
        let content = try Fixtures.content(of: vector)
        let lines = try vector.array("lines").map { try Fixtures.recipeLine($0) }
        let recipe = Fixtures.recipe(lines: lines, baseServings: try vector.int("baseServings"))
        let rows = try Fixtures.rows(try vector.array("rows"), content: content)
        let today = try vector.day("today")

        var swaps: [String: String] = [:]
        if let list = try vector.input["swaps"]?.array() {
            for pair in list {
                swaps[try pair.required("ingredientId").string()] = try pair.required("substituteId").string()
            }
        }
        let presenceOn = Set(try vector.array("presenceOn").map { try $0.string() })

        let proposals = Cooking.propose(
            recipe: recipe,
            servings: try vector.int("servings"),
            swaps: swaps,
            rows: rows,
            content: content,
            today: today
        )
        let result = Cooking.apply(proposals, presenceOn: presenceOn, to: rows, today: today)

        // A proposal: line, kind, unit, amount (0 for presence) and the stock line.
        struct ProposalCheck: Equatable {
            let line: Int
            let kind: String
            let unit: String
            let amount: Decimal
            let youHave: String
        }
        // A row after the cook.
        struct RowCheck: Equatable {
            let id: String
            let quantity: Decimal
            let startingQuantity: Decimal
            let unit: String
        }
        // An event of the cook.
        struct EventCheck: Equatable {
            let outcome: String
            let source: String
            let ingredientId: String?
            let quantity: Decimal
            let unit: String
            let daysLeftAtEvent: Int
        }

        let gotProposals = proposals.map { proposal in
            ProposalCheck(
                line: proposal.lineIndex,
                kind: proposal.kind.rawValue,
                unit: proposal.unit.rawValue,
                amount: proposal.amount,
                youHave: Cooking.stockLine(for: proposal, rows: rows, today: today)
            )
        }
        let wantProposals = try vector.expected.required("proposals").array().map { value in
            let amount = value["amount"].flatMap { $0.isNull ? nil : (try? $0.decimalText()) } ?? 0
            return ProposalCheck(
                line: try value.required("line").int(),
                kind: try value.required("kind").string(),
                unit: try value.required("unit").string(),
                amount: amount,
                youHave: try value.required("youHave").string()
            )
        }
        #expect(gotProposals == wantProposals, "\(vector.label) proposals")

        let gotRows = result.rows.map { row in
            RowCheck(id: row.id, quantity: row.quantity, startingQuantity: row.startingQuantity, unit: row.unit.rawValue)
        }.sorted { $0.id < $1.id }
        let wantRows = try vector.expected.required("after").array().map { value in
            RowCheck(
                id: try value.required("id").string(),
                quantity: try value.required("quantity").decimalText(),
                startingQuantity: try value.required("startingQuantity").decimalText(),
                unit: try value.required("unit").string()
            )
        }.sorted { $0.id < $1.id }
        #expect(gotRows == wantRows, "\(vector.label) after")

        let gotEvents = result.events.map { event in
            EventCheck(
                outcome: event.outcome.rawValue,
                source: event.source.rawValue,
                ingredientId: event.ingredientId,
                quantity: event.quantity,
                unit: event.unit.rawValue,
                daysLeftAtEvent: event.daysLeftAtEvent
            )
        }
        let wantEvents = try vector.expected.required("events").array().map { value in
            EventCheck(
                outcome: try value.required("outcome").string(),
                source: try value.required("source").string(),
                ingredientId: try value.optionalText("ingredientId"),
                quantity: try value.required("quantity").decimalText(),
                unit: try value.required("unit").string(),
                daysLeftAtEvent: try value.required("daysLeftAtEvent").int()
            )
        }
        #expect(gotEvents == wantEvents, "\(vector.label) events")

        // The vectors do not carry the name and the zone of an event: check
        // that each one is the name and the zone of a row the cook removed.
        for event in result.events {
            let cameFromARow = rows.contains { row in
                row.ingredientId == event.ingredientId && row.name == event.name && row.zone == event.zone
            }
            #expect(cameFromARow, "\(vector.label) event name and zone")
        }

        // A presence proposal has amount 0, stock 0 and the row that expires
        // first; an amount proposal has no row.
        for proposal in proposals {
            if proposal.kind == .presence {
                let own = Availability.rows(of: proposal.ingredientId, in: rows, today: today).sorted(by: Cooking.rowOrder)
                #expect(proposal.amount == 0 && proposal.stock == 0, "\(vector.label) presence")
                #expect(proposal.rowId == own.first?.id, "\(vector.label) presence row")
            } else {
                #expect(proposal.rowId == nil, "\(vector.label) amount row")
            }
        }
    }

    @Test("B-21 Home", arguments: try Fixtures.vectors(of: "B-21"))
    func b21(_ vector: Vector) throws {
        let content = try Fixtures.content()
        switch try vector.string("kind") {
        case "counts":
            let rows = try Fixtures.kitchen(try vector.string("kitchen"), content: content)
            let counts = HomeRules.counts(rows: rows, today: try vector.day("today"))
            let got = JSONValue.object([
                "alertCount": .int(counts.alertCount),
                "alertRows": .array(counts.alertRows.map { .string($0) }),
                "expiringSoon": .int(counts.expiringSoon),
                "lowStock": .int(counts.lowStock),
                "almostEmpty": .int(counts.almostEmpty),
            ])
            #expect(got == vector.expected, "\(vector.label)")
        case "cookNext", "cookNextRows":
            let rows: [Row]
            if let kitchen = try vector.optionalText("kitchen") {
                rows = try Fixtures.kitchen(kitchen, content: content)
            } else {
                rows = try Fixtures.rows(try vector.array("rows"), content: content)
            }
            let ordered = Matching.suggestions(
                content: content,
                rows: rows,
                today: try vector.day("today"),
                servings: [:]
            )
            let next = HomeRules.cookNext(ordered)
            if vector.expected.isNull {
                #expect(next == nil, "\(vector.label)")
            } else {
                let match = try #require(next)
                let recipeId = try vector.expected.required("recipeId").string()
                let line = try vector.expected.required("line").string()
                #expect(match.recipe.id == recipeId, "\(vector.label)")
                #expect(HomeRules.cookNextLine(match, content: content) == line, "\(vector.label) line")
            }
        default:
            Issue.record("unknown kind \(vector.label)")
        }
    }

    @Test("B-23 share text", arguments: try Fixtures.vectors(of: "B-23"))
    func b23(_ vector: Vector) throws {
        let content = try Fixtures.content()
        let recipeId = try vector.string("recipeId")
        let recipe = try #require(content.recipe(recipeId))
        let shown = try vector.array("shown").map { value -> ShownState in
            let text = try value.string()
            guard let state = ShownState(rawValue: text) else { throw FixtureError.bad("shown \(text)") }
            return state
        }
        let got = ShareText.text(
            recipe: recipe,
            servings: try vector.int("servings"),
            shown: shown,
            content: content
        )
        if vector.expected.isNull {
            #expect(got == nil, "\(vector.label)")
        } else {
            let want = try vector.expected.string()
            #expect(got == want, "\(vector.label)")
        }
    }
}
