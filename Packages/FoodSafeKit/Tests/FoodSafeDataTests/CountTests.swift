import FoodSafeCore
@testable import FoodSafeData
import Foundation
import SwiftData
import Testing

@MainActor
@Suite("Data: counting")
struct CountTests {
    @Test("I-14 rowCount counts every stored row, including one that fails I-11")
    func countsEveryRow() throws {
        let store = try makeStore()
        _ = try store.add(draft(name: "Good"), at: 0)
        store.testContext.insert(StoredRow(
            id: testUUID(9),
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
        ))
        try store.testContext.save()
        #expect(store.rowCount() == 2)
        #expect(try store.stock().count == 1)
    }

    @Test("I-14 rowCount is nil when the fetch fails")
    func nilOnFailure() throws {
        let store = try makeStore()
        store.countRows = { _, _ in throw NSError(domain: "test", code: 9) }
        #expect(store.rowCount() == nil)
    }
}
