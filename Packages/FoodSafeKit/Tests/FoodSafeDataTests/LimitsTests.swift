import FoodSafeCore
@testable import FoodSafeData
import Foundation
import SwiftData
import Testing

@MainActor
@Suite("Data: limits")
struct LimitsTests {
    @Test("I-11 to I-17 the constants equal the table of DATA-MODEL §5")
    func constants() {
        #expect(StoreLimits.maxRows == 500)
        #expect(StoreLimits.maxNameScalars == 60)
        #expect(StoreLimits.maxNoteScalars == 200)
        #expect(StoreLimits.maxQuantityHundredths == 9_999_999)
        #expect(StoreLimits.maxServings == 12)
        #expect(StoreLimits.timerSumTolerance == 0.001)
    }

    @Test("I-14 the 500th row is added, the 501st is full, a removal makes room, and the starter adds none over 500")
    func rowLimit() throws {
        let store = try makeStore()
        for index in 1...500 {
            _ = try store.add(draft(name: "Item \(index)"), at: index)
        }
        #expect(store.rowCount() == 500)
        #expect(throws: WriteError.full) {
            try store.add(draft(name: "Over"), at: 501)
        }
        let first = try #require(try store.stock().first)
        let removal = try store.remove(id: first.id, kind: .delete, at: 0, today: someDay)
        _ = try store.add(draft(name: "After"), at: 502)
        #expect(store.rowCount() == 500)
        #expect(throws: WriteError.full) {
            try store.restore(removal)
        }
    }

    @Test("I-14 the starter list is all or none")
    func starterLimit() throws {
        let store = try makeStore()
        for index in 1...500 {
            _ = try store.add(draft(name: "Item \(index)"), at: index)
        }
        let ingredient = TestContent.ingredient("salt")
        #expect(throws: WriteError.full) {
            try store.applyStarter([ingredient], today: someDay, at: 0)
        }
        #expect(store.rowCount() == 500)
        let afterStarter = try store.settings()
        #expect(afterStarter.starterDone == false)

        let first = try #require(try store.stock().first)
        _ = try store.remove(id: first.id, kind: .delete, at: 0, today: someDay)
        try store.applyStarter([ingredient], today: someDay, at: 0)
        #expect(store.rowCount() == 500)
        let finalSettings = try store.settings()
        #expect(finalSettings.starterDone)
    }

    @Test("I-11 a starter row's name is cleaned before it is written")
    func starterNameIsCleaned() throws {
        let store = try makeStore()
        try store.applyStarter([TestContent.ingredient("spice", name: "Spice\tFine")], today: someDay, at: 0)
        let row = try store.testContext.fetch(FetchDescriptor<StoredRow>()).first
        let stored = try #require(row)
        #expect(stored.name == "Spice Fine")
        #expect(StoredChecks.rowIsValid(stored))
    }

    @Test("I-14 applyStarter of an empty list only sets starterDone, even over 500 rows")
    func emptyStarterOverLimit() throws {
        let store = try makeStore()
        for index in 1...501 {
            store.testContext.insert(StoredRow(
                id: testUUID(index),
                ingredientId: nil,
                name: "Item",
                quantityHundredths: 1,
                startingHundredths: 1,
                unitRaw: "g",
                zoneRaw: "pantry",
                expiryDay: 0,
                addedAt: 0,
                isEstimate: false,
                notes: ""
            ))
        }
        try store.testContext.save()

        try store.applyStarter([], today: someDay, at: 0)
        let settings = try store.settings()
        #expect(settings.starterDone)
        #expect(store.rowCount() == 501)
    }

    @Test("I-11 names and notes of 60 and 200 scalars pass and are cut beyond")
    func nameAndNoteLimits() throws {
        let store = try makeStore()
        let name60 = String(repeating: "a", count: 60)
        let note200 = String(repeating: "b", count: 200)
        let exact = try store.add(draft(name: name60, notes: note200), at: 0)
        #expect(exact.row.name.unicodeScalars.count == 60)
        #expect(exact.notes.unicodeScalars.count == 200)

        let long = try store.add(
            draft(name: String(repeating: "c", count: 61), notes: String(repeating: "d", count: 201)),
            at: 0
        )
        #expect(long.row.name == String(repeating: "c", count: 60))
        #expect(long.notes == String(repeating: "d", count: 200))
    }
}
