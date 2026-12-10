import FoodSafeCore
@testable import FoodSafeData
import Foundation
import SwiftData
import Testing

@MainActor
@Suite("Data: the check")
struct CheckTests {
    func brokenRow(_ number: Int, unit: String = "not-a-unit") -> StoredRow {
        StoredRow(
            id: testUUID(number),
            ingredientId: nil,
            name: "Broken",
            quantityHundredths: 1,
            startingHundredths: 1,
            unitRaw: unit,
            zoneRaw: "pantry",
            expiryDay: 0,
            addedAt: 0,
            isEstimate: false,
            notes: ""
        )
    }

    @Test("I-11 to I-18 a healthy store sends nothing")
    func healthy() throws {
        let sink = RecordingSink()
        _ = try makeStore(sink: sink)
        #expect(sink.events.isEmpty)
    }

    @Test("I-11 row: one report however many rows fail, the rows are kept, and stock leaves them out")
    func rowCheck() throws {
        let sink = RecordingSink()
        let store = try makeStore(sink: sink)
        store.testContext.insert(brokenRow(1))
        store.testContext.insert(brokenRow(2))
        try store.testContext.save()

        try store.runCheck()
        #expect(sink.details == ["row"])
        #expect(try store.stock().isEmpty)
        #expect(store.rowCount() == 2)
        #expect(try store.testContext.fetchCount(FetchDescriptor<StoredRow>()) == 2)

        try store.runCheck()
        #expect(sink.count(of: .stateInvalid) == 1)
    }

    @Test("I-11 row: two rows with one id are both left out")
    func duplicateRow() throws {
        let store = try makeStore()
        let first = try store.add(draft(name: "One"), at: 0)
        store.testContext.insert(StoredRow(
            id: first.id,
            ingredientId: nil,
            name: "Two",
            quantityHundredths: 1,
            startingHundredths: 1,
            unitRaw: "g",
            zoneRaw: "pantry",
            expiryDay: 0,
            addedAt: 0,
            isEstimate: false,
            notes: ""
        ))
        try store.testContext.save()
        #expect(try store.stock().isEmpty)
    }

    @Test("I-16 session: a broken session deletes every session and timer")
    func sessionCheck() throws {
        let sink = RecordingSink()
        let store = try makeStore(sink: sink)
        store.testContext.insert(StoredSession(
            recipeId: "no-such-recipe",
            servings: 2,
            currentStep: 1,
            swapsText: "",
            startedAt: 0,
            touchedAt: 0
        ))
        store.testContext.insert(StoredTimer(stepPosition: 1, startedAt: 0, duration: 60, endsAt: 60, alarmId: nil))
        try store.testContext.save()

        try store.runCheck()
        #expect(sink.details == ["session"])
        #expect(try store.session() == nil)
        #expect(try store.testContext.fetchCount(FetchDescriptor<StoredTimer>()) == 0)
    }

    @Test("I-16 session: a repeated swap ingredient fails I-16")
    func badSwaps() throws {
        let sink = RecordingSink()
        let store = try makeStore(sink: sink)
        store.testContext.insert(StoredSession(
            recipeId: "tomato-pasta",
            servings: 2,
            currentStep: 1,
            swapsText: "a=b;a=c",
            startedAt: 0,
            touchedAt: 0
        ))
        try store.testContext.save()

        try store.runCheck()
        #expect(sink.events.filter { $0.code == .stateInvalid }.map(\.detail) == ["session"])
        #expect(try store.session() == nil)
    }

    @Test("I-16 session: two stored sessions are both deleted")
    func twoSessions() throws {
        let sink = RecordingSink()
        let store = try makeStore(sink: sink)
        for _ in 0..<2 {
            store.testContext.insert(StoredSession(
                recipeId: "tomato-pasta",
                servings: 2,
                currentStep: 1,
                swapsText: "",
                startedAt: 0,
                touchedAt: 0
            ))
        }
        try store.testContext.save()

        try store.runCheck()
        #expect(sink.details == ["session"])
        #expect(try store.session() == nil)
        #expect(try store.testContext.fetchCount(FetchDescriptor<StoredSession>()) == 0)
    }

    @Test("I-17 timer: a broken timer is deleted, and a timer without a session too")
    func timerCheck() throws {
        let sink = RecordingSink()
        let store = try makeStore(sink: sink)
        try store.startSession(recipeId: "tomato-pasta", servings: 2, swaps: [:], now: 0)
        store.testContext.insert(StoredTimer(stepPosition: 1, startedAt: 0, duration: 0, endsAt: 0, alarmId: nil))
        try store.testContext.save()

        try store.runCheck()
        #expect(sink.events.filter { $0.code == .stateInvalid }.map(\.detail) == ["timer"])
        #expect(try store.testContext.fetchCount(FetchDescriptor<StoredTimer>()) == 0)
        #expect(try store.session() != nil)
    }

    @Test("I-17 timer: a bad alarm id is cleared by a real commit and the timer is kept")
    func badAlarmId() throws {
        let sink = RecordingSink()
        let box = StoreBox()
        let store = try makeStore(sink: sink, box: box)
        try store.startSession(recipeId: "tomato-pasta", servings: 2, swaps: [:], now: 0)
        let timer = StoredTimer(stepPosition: 1, startedAt: 0, duration: 60, endsAt: 60, alarmId: "Not-A-UUID")
        store.testContext.insert(timer)
        try store.testContext.save()
        let before = box.commitCount

        try store.runCheck()
        #expect(box.commitCount == before + 1)
        #expect(timer.alarmId == nil)
        #expect(try store.testContext.fetchCount(FetchDescriptor<StoredTimer>()) == 1)
        let details = sink.events.filter { $0.code == .stateInvalid }.map(\.detail)
        #expect(details == ["timer"])
    }

    @Test("I-17 timer: a valid alarm id survives the check with no event and no commit")
    func validAlarmId() throws {
        let sink = RecordingSink()
        let box = StoreBox()
        let store = try makeStore(sink: sink, box: box)
        try store.startSession(recipeId: "tomato-pasta", servings: 2, swaps: [:], now: 0)
        _ = try store.startTimer(step: 1, seconds: 60, now: 0)
        let alarmId = testUUID(3)
        try store.setAlarmId(step: 1, alarmId)
        let before = box.commitCount

        try store.runCheck()
        #expect(box.commitCount == before)
        #expect(try store.session()?.timers.first?.alarmId == alarmId)
        #expect(sink.events.filter { $0.code == .stateInvalid }.isEmpty)
    }

    @Test("I-17 timer: a repeated step deletes both timers")
    func repeatedStep() throws {
        let store = try makeStore()
        try store.startSession(recipeId: "tomato-pasta", servings: 2, swaps: [:], now: 0)
        for _ in 0..<2 {
            store.testContext.insert(StoredTimer(stepPosition: 1, startedAt: 0, duration: 60, endsAt: 60, alarmId: nil))
        }
        try store.testContext.save()

        try store.runCheck()
        #expect(try store.testContext.fetchCount(FetchDescriptor<StoredTimer>()) == 0)
    }

    @Test("I-18 settings: the highest revision is kept and the others deleted")
    func duplicateSettings() throws {
        let sink = RecordingSink()
        let store = try makeStore(sink: sink)
        let first = try #require(try store.testContext.fetch(FetchDescriptor<StoredSettings>()).first)
        first.revision = 5
        store.testContext.insert(StoredSettings(
            reminderEnabled: true,
            reminderMinute: 60,
            welcomeDone: true,
            starterDone: true,
            revision: 9
        ))
        try store.testContext.save()

        try store.runCheck()
        #expect(sink.details == ["settings"])
        let all = try store.testContext.fetch(FetchDescriptor<StoredSettings>())
        #expect(all.count == 1)
        #expect(all.first?.revision == 9)
    }

    @Test("I-18 settings: a broken record is replaced by its defaults, keeping the flags")
    func brokenSettings() throws {
        let sink = RecordingSink()
        let store = try makeStore(sink: sink)
        let record = try #require(try store.testContext.fetch(FetchDescriptor<StoredSettings>()).first)
        record.reminderMinute = 2000
        record.welcomeDone = true
        record.starterDone = true
        record.reminderEnabled = true
        record.revision = -3

        try store.runCheck()
        #expect(sink.details == ["settings"])
        #expect(record.reminderMinute == Policy.defaultReminderMinute)
        #expect(record.revision == 0)
        #expect(record.welcomeDone)
        #expect(record.starterDone)
        #expect(record.reminderEnabled)
    }

    @Test("I-18 settings: an empty store is the first launch and nothing is reported")
    func noSettings() throws {
        let sink = RecordingSink()
        let store = try makeStore(sink: sink)
        for record in try store.testContext.fetch(FetchDescriptor<StoredSettings>()) {
            store.testContext.delete(record)
        }
        try store.testContext.save()

        try store.runCheck()
        #expect(sink.events.isEmpty)
        #expect(try store.testContext.fetchCount(FetchDescriptor<StoredSettings>()) == 1)
    }

    @Test("I-18 saved: a broken record and a repeated recipe are deleted")
    func savedCheck() throws {
        let sink = RecordingSink()
        let store = try makeStore(sink: sink)
        store.testContext.insert(StoredSaved(recipeId: "Bad Id", savedAt: 0))
        store.testContext.insert(StoredSaved(recipeId: "tomato-pasta", savedAt: 0))
        store.testContext.insert(StoredSaved(recipeId: "tomato-pasta", savedAt: 1))
        try store.testContext.save()

        try store.runCheck()
        #expect(sink.details == ["saved"])
        #expect(try store.saved() == ["tomato-pasta"])
        #expect(try store.testContext.fetchCount(FetchDescriptor<StoredSaved>()) == 1)
    }
}
