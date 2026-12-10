import FoodSafeCore
@testable import FoodSafeData
import Foundation
import SwiftData
import Testing

@MainActor
@Suite("Data: saved recipes")
struct SavedTests {
    @Test("I-18 saving twice leaves one record, and removing removes it")
    func saveAndRemove() throws {
        let store = try makeStore()
        try store.setSaved("tomato-pasta", true, at: 10)
        try store.setSaved("tomato-pasta", true, at: 20)
        #expect(try store.saved() == ["tomato-pasta"])
        #expect(try store.testContext.fetchCount(FetchDescriptor<StoredSaved>()) == 1)
        try store.setSaved("omelette", true, at: 30)
        #expect(try store.saved() == ["tomato-pasta", "omelette"])
        try store.setSaved("tomato-pasta", false, at: 40)
        #expect(try store.saved() == ["omelette"])
    }

    @Test("I-18 a saved recipe id must have the shape of I-01")
    func badId() throws {
        let store = try makeStore()
        #expect(throws: WriteError.invalid("recipe")) {
            try store.setSaved("Bad Id", true, at: 0)
        }
        #expect(try store.saved().isEmpty)
    }
}
