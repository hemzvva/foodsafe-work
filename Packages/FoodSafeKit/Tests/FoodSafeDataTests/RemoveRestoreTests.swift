import FoodSafeCore
@testable import FoodSafeData
import Foundation
import SwiftData
import Testing

@MainActor
@Suite("Data: remove and restore")
struct RemoveRestoreTests {
    @Test("T-11 usedUp writes one outcome with the row's fields, in the same save")
    func usedUp() throws {
        let box = StoreBox()
        let store = try makeStore(box: box)
        let expiry = someDay.adding(days: 5)
        let added = try store.add(
            draft(ingredientId: "tomato", name: "Tomato", quantity: 3, unit: .g, zone: .fridge, expiry: expiry),
            at: 0
        )
        let commitsBefore = box.commitCount
        let removal = try store.remove(id: added.id, kind: .usedUp, at: 100, today: someDay)
        #expect(box.commitCount == commitsBefore + 1)
        #expect(removal.record == added)
        let outcomeId = try #require(removal.outcomeId)
        let outcomes = try store.testContext.fetch(FetchDescriptor<StoredOutcome>())
        #expect(outcomes.count == 1)
        let outcome = try #require(outcomes.first)
        #expect(outcome.id == outcomeId)
        #expect(outcome.outcomeRaw == "used")
        #expect(outcome.sourceRaw == "manual")
        #expect(outcome.ingredientId == "tomato")
        #expect(outcome.name == "tomato")
        #expect(outcome.quantityHundredths == 300)
        #expect(outcome.unitRaw == "g")
        #expect(outcome.zoneRaw == "fridge")
        #expect(outcome.daysLeftAtEvent == 5)
        #expect(outcome.instant == 100)
        #expect(outcome.dayNumber == someDay.dayNumber)
        #expect(try store.stock().isEmpty)
    }

    @Test("T-11 thrownAway writes an outcome, delete writes none")
    func thrownAwayAndDelete() throws {
        let store = try makeStore()
        let thrown = try store.add(draft(name: "Thrown"), at: 0)
        let thrownRemoval = try store.remove(id: thrown.id, kind: .thrownAway, at: 1, today: someDay)
        let deleted = try store.add(draft(name: "Deleted"), at: 0)
        let deleteRemoval = try store.remove(id: deleted.id, kind: .delete, at: 2, today: someDay)
        #expect(deleteRemoval.outcomeId == nil)
        let outcomes = try store.testContext.fetch(FetchDescriptor<StoredOutcome>())
        #expect(outcomes.count == 1)
        #expect(outcomes.first?.id == thrownRemoval.outcomeId)
        #expect(outcomes.first?.outcomeRaw == "thrownAway")
    }

    @Test("T-11 restore brings the row back with its id and removes the outcome")
    func restore() throws {
        let store = try makeStore()
        let added = try store.add(draft(name: "Back", quantity: 2, notes: "note"), at: 10)
        let removal = try store.remove(id: added.id, kind: .usedUp, at: 100, today: someDay)
        try store.restore(removal)
        let stock = try store.stock()
        #expect(stock.count == 1)
        #expect(stock.first == added)
        #expect(try store.testContext.fetch(FetchDescriptor<StoredOutcome>()).isEmpty)
    }

    @Test("T-11 restore refuses a row id that is already stored")
    func restoreDuplicate() throws {
        let store = try makeStore()
        let added = try store.add(draft(name: "Back"), at: 0)
        let removal = try store.remove(id: added.id, kind: .delete, at: 0, today: someDay)
        try store.restore(removal)
        #expect(throws: WriteError.invalid("row")) {
            try store.restore(removal)
        }
    }
}
