import FoodSafeCore
@testable import FoodSafeData
import Foundation
import SwiftData
import Testing

@MainActor
@Suite("Data: a confirmed cook")
struct CookTests {
    @Test("B-16 a cook deletes, shrinks and writes outcomes, and ends the session")
    func applyCook() throws {
        let sink = RecordingSink()
        let store = try makeStore(sink: sink)
        let a = try store.add(draft(name: "A", quantity: 5), at: 0)
        let b = try store.add(draft(name: "B", quantity: 4), at: 1)
        let c = try store.add(draft(name: "C", quantity: 3), at: 2)

        let broken = StoredRow(
            id: testUUID(999),
            ingredientId: nil,
            name: "Broken",
            quantityHundredths: 1,
            startingHundredths: 1,
            unitRaw: "not-a-unit",
            zoneRaw: "pantry",
            expiryDay: 0,
            addedAt: 0,
            isEstimate: false,
            notes: ""
        )
        store.testContext.insert(broken)
        try store.testContext.save()

        try store.startSession(recipeId: "tomato-pasta", servings: 2, swaps: [:], now: 10)
        _ = try store.startTimer(step: 1, seconds: 60, now: 10)

        let shrunkB = Row(
            id: b.row.id,
            ingredientId: b.row.ingredientId,
            name: b.row.name,
            quantity: 1,
            startingQuantity: b.row.startingQuantity,
            unit: b.row.unit,
            zone: b.row.zone,
            expiry: b.row.expiry,
            addedAt: b.row.addedAt,
            isEstimate: b.row.isEstimate
        )
        let event = OutcomeEvent(
            outcome: .used,
            source: .cook,
            ingredientId: a.row.ingredientId,
            name: a.row.name,
            quantity: a.row.quantity,
            unit: a.row.unit,
            zone: a.row.zone,
            daysLeftAtEvent: 2
        )
        let result = CookResult(rows: [shrunkB, c.row], events: [event])
        try store.applyCook(result, from: [a.row, b.row, c.row], at: 500, today: someDay)

        let stock = try store.stock()
        #expect(stock.count == 2)
        #expect(stock.first { $0.id == a.id } == nil)
        #expect(stock.first { $0.id == b.id }?.row.quantity == 1)
        #expect(stock.first { $0.id == c.id } == c)
        #expect(try store.testContext.fetchCount(FetchDescriptor<StoredRow>()) == 3)

        let outcomes = try store.testContext.fetch(FetchDescriptor<StoredOutcome>())
        #expect(outcomes.count == 1)
        let outcome = try #require(outcomes.first)
        #expect(outcome.name == "A")
        #expect(outcome.quantityHundredths == 500)
        #expect(outcome.instant == 500)
        #expect(outcome.dayNumber == someDay.dayNumber)
        #expect(outcome.sourceRaw == "cook")

        #expect(try store.session() == nil)
        #expect(try store.testContext.fetchCount(FetchDescriptor<StoredTimer>()) == 0)
        #expect(sink.count(of: .cookFinish) == 1)
        #expect(sink.events.filter { $0.code == .cookFinish }.last?.detail == "used=2")
    }

    @Test("I-15 a cook's outcome name is cleaned before it is written")
    func cookOutcomeNameIsCleaned() throws {
        let store = try makeStore()
        let longName = String(repeating: "c", count: 70)
        let event = OutcomeEvent(
            outcome: .used,
            source: .cook,
            ingredientId: nil,
            name: longName,
            quantity: 1,
            unit: .g,
            zone: .pantry,
            daysLeftAtEvent: 0
        )
        try store.applyCook(CookResult(rows: [], events: [event]), from: [], at: 0, today: someDay)
        let outcome = try #require(try store.testContext.fetch(FetchDescriptor<StoredOutcome>()).first)
        #expect(outcome.name.unicodeScalars.count == StoreLimits.maxNameScalars)
        #expect(StoredChecks.outcomeIsValid(outcome))
    }
}
