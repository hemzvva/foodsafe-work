import FoodSafeCore
@testable import FoodSafeData
import Foundation
import SwiftData
import Testing

@MainActor
@Suite("Data: failures")
struct FailureTests {
    @Test("store.save.fail a failed commit rolls back, sends store.save.fail and throws saveFailed")
    func failedCommit() throws {
        let sink = RecordingSink()
        let box = StoreBox()
        let store = try makeStore(sink: sink, box: box)
        let kept = try store.add(draft(name: "Kept"), at: 0)

        box.failCommit = true
        #expect(throws: WriteError.saveFailed) {
            try store.add(draft(name: "Lost"), at: 1)
        }
        #expect(sink.events.count == 1)
        #expect(sink.events.first?.code == .storeSaveFail)
        #expect(sink.events.first?.detail == "add:test:42")

        let stock = try store.stock()
        #expect(stock.count == 1)
        #expect(stock.first == kept)
    }

    @Test("store.save.fail each operation names itself in store.save.fail")
    func operationWords() throws {
        let sink = RecordingSink()
        let box = StoreBox()
        let store = try makeStore(sink: sink, box: box)
        let added = try store.add(draft(name: "A"), at: 0)
        try store.startSession(recipeId: "tomato-pasta", servings: 2, swaps: [:], now: 0)
        _ = try store.startTimer(step: 1, seconds: 60, now: 0)

        box.failCommit = true
        #expect(throws: WriteError.saveFailed) { try store.update(id: added.id, draft(name: "B")) }
        #expect(throws: WriteError.saveFailed) {
            try store.remove(id: added.id, kind: .delete, at: 0, today: someDay)
        }
        #expect(throws: WriteError.saveFailed) { try store.setStep(2, now: 1) }
        #expect(throws: WriteError.saveFailed) { _ = try store.extendTimer(step: 1, now: 1) }
        #expect(throws: WriteError.saveFailed) { try store.setReminder(enabled: true, minute: 60) }
        #expect(throws: WriteError.saveFailed) { try store.setSaved("tomato-pasta", true, at: 0) }

        let words = sink.events.filter { $0.code == .storeSaveFail }.map { String($0.detail.split(separator: ":").first ?? "") }
        #expect(words == ["update", "remove", "session", "timer", "settings", "saved"])
    }
}
