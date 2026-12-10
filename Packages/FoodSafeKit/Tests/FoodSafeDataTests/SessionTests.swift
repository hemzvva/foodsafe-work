import FoodSafeCore
@testable import FoodSafeData
import Foundation
import SwiftData
import Testing

@MainActor
@Suite("Data: sessions and timers")
struct SessionTests {
    @Test("I-16 session reports a malformed swaps text instead of reading empty swaps")
    func malformedSwapsRead() throws {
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

        #expect(try store.session() == nil)
        let details = sink.events.filter { $0.code == .stateInvalid }.map(\.detail)
        #expect(details == ["session"])
    }

    @Test("I-16 startSession stores step 1 with no timer, and refuses a second one")
    func start() throws {
        let store = try makeStore()
        try store.startSession(recipeId: "tomato-pasta", servings: 2, swaps: ["tomato": "pasta"], now: 1000.25)
        let session = try #require(try store.session())
        #expect(session.recipeId == "tomato-pasta")
        #expect(session.servings == 2)
        #expect(session.currentStep == 1)
        #expect(session.swaps == ["tomato": "pasta"])
        #expect(session.startedAt == 1000.25)
        #expect(session.touchedAt == 1000.25)
        #expect(session.timers.isEmpty)
        #expect(throws: WriteError.sessionExists) {
            try store.startSession(recipeId: "omelette", servings: 1, swaps: [:], now: 0)
        }
    }

    @Test("I-16 startSession refuses an unknown recipe and a bad servings count")
    func startChecks() throws {
        let store = try makeStore()
        #expect(throws: WriteError.invalid("recipe")) {
            try store.startSession(recipeId: "no-such", servings: 2, swaps: [:], now: 0)
        }
        #expect(throws: WriteError.invalid("servings")) {
            try store.startSession(recipeId: "tomato-pasta", servings: 0, swaps: [:], now: 0)
        }
        #expect(throws: WriteError.invalid("servings")) {
            try store.startSession(recipeId: "tomato-pasta", servings: 13, swaps: [:], now: 0)
        }
    }

    @Test("I-16 startSession refuses a swap id that is not an I-01 id")
    func badSwaps() throws {
        let sink = RecordingSink()
        let store = try makeStore(sink: sink)
        #expect(throws: WriteError.invalid("recipe")) {
            try store.startSession(recipeId: "tomato-pasta", servings: 2, swaps: ["bad=id": "tomato"], now: 0)
        }
        #expect(throws: WriteError.invalid("recipe")) {
            try store.startSession(recipeId: "tomato-pasta", servings: 2, swaps: ["tomato": "bad;id"], now: 0)
        }
        #expect(try store.session() == nil)
        let details = sink.events.filter { $0.code == .stateInvalid }.map(\.detail)
        #expect(details == ["session", "session"])
    }

    @Test("I-16 setStep follows the recipe's steps and touches the session")
    func steps() throws {
        let store = try makeStore()
        #expect(throws: WriteError.notFound) { try store.setStep(1, now: 0) }
        try store.startSession(recipeId: "tomato-pasta", servings: 2, swaps: [:], now: 0)
        #expect(throws: WriteError.invalid("step")) { try store.setStep(0, now: 1) }
        #expect(throws: WriteError.invalid("step")) { try store.setStep(4, now: 1) }
        try store.setStep(2, now: 5)
        let session = try #require(try store.session())
        #expect(session.currentStep == 2)
        #expect(session.touchedAt == 5)
    }

    @Test("I-17 startTimer replaces the step's timer and extendTimer adds a minute")
    func timers() throws {
        let sink = RecordingSink()
        let store = try makeStore(sink: sink)
        #expect(throws: WriteError.notFound) { _ = try store.startTimer(step: 1, seconds: 60, now: 0) }
        try store.startSession(recipeId: "tomato-pasta", servings: 2, swaps: [:], now: 0)
        #expect(throws: WriteError.invalid("step")) { _ = try store.startTimer(step: 4, seconds: 60, now: 0) }
        #expect(throws: WriteError.invalid("seconds")) { _ = try store.startTimer(step: 1, seconds: 0, now: 0) }

        let first = try store.startTimer(step: 1, seconds: 90, now: 10)
        #expect(first.times == TimerTimes(startedAt: 10, duration: 90, endsAt: 100))
        let second = try store.startTimer(step: 1, seconds: 30, now: 20)
        #expect(second.times == TimerTimes(startedAt: 20, duration: 30, endsAt: 50))
        #expect(try store.testContext.fetchCount(FetchDescriptor<StoredTimer>()) == 1)

        let extended = try store.extendTimer(step: 1, now: 30)
        #expect(extended.times.duration == 90)
        #expect(extended.times.endsAt == 110)
        #expect(try store.session()?.timers.first?.times == extended.times)

        #expect(sink.count(of: .timerStart) == 2)
        #expect(sink.count(of: .timerExtend) == 1)
        #expect(sink.details.suffix(2) == ["1", "1"])
    }

    @Test("I-17 extendTimer and removeTimer need a timer, and removeTimer is quiet without one")
    func timerEdges() throws {
        let box = StoreBox()
        let store = try makeStore(box: box)
        try store.startSession(recipeId: "tomato-pasta", servings: 2, swaps: [:], now: 0)
        #expect(throws: WriteError.notFound) { _ = try store.extendTimer(step: 1, now: 0) }

        let before = box.commitCount
        try store.removeTimer(step: 1, now: 1)
        #expect(box.commitCount == before)
        #expect(try store.session()?.touchedAt == 0)

        _ = try store.startTimer(step: 1, seconds: 60, now: 0)
        try store.removeTimer(step: 1, now: 2)
        #expect(try store.session()?.timers.isEmpty == true)
        #expect(try store.session()?.touchedAt == 2)
    }

    @Test("I-17 setAlarmId stores and clears the alarm id")
    func alarmId() throws {
        let store = try makeStore()
        try store.startSession(recipeId: "tomato-pasta", servings: 2, swaps: [:], now: 0)
        _ = try store.startTimer(step: 1, seconds: 60, now: 0)
        #expect(throws: WriteError.notFound) { try store.setAlarmId(step: 2, testUUID(1)) }
        try store.setAlarmId(step: 1, testUUID(1))
        #expect(try store.session()?.timers.first?.alarmId == testUUID(1))
        let upper = "AAAAAAAA-BBBB-4CCC-8DDD-EEEEEEEEEEEE"
        try store.setAlarmId(step: 1, upper)
        #expect(try store.session()?.timers.first?.alarmId == upper.lowercased())
        try store.setAlarmId(step: 1, nil)
        #expect(try store.session()?.timers.first?.alarmId == nil)
    }

    @Test("I-16 endSession deletes the session and its timers, and does nothing without one")
    func end() throws {
        let box = StoreBox()
        let store = try makeStore(box: box)
        let before = box.commitCount
        try store.endSession()
        #expect(box.commitCount == before)
        try store.startSession(recipeId: "tomato-pasta", servings: 2, swaps: [:], now: 0)
        _ = try store.startTimer(step: 1, seconds: 60, now: 0)
        try store.endSession()
        #expect(try store.session() == nil)
        #expect(try store.testContext.fetchCount(FetchDescriptor<StoredTimer>()) == 0)
    }

    @Test("B-22 discardSessionIfIdle keeps a session at exactly six hours and with a timer that ends later")
    func discard() throws {
        let sink = RecordingSink()
        let store = try makeStore(sink: sink)
        try store.startSession(recipeId: "tomato-pasta", servings: 2, swaps: [:], now: 0)
        #expect(try store.discardSessionIfIdle(now: 21600) == false)
        #expect(try store.session() != nil)

        _ = try store.startTimer(step: 1, seconds: 30_000, now: 0)
        #expect(try store.discardSessionIfIdle(now: 21_601) == false)
        #expect(try store.session() != nil)

        #expect(try store.discardSessionIfIdle(now: 30_001) == true)
        #expect(try store.session() == nil)
        #expect(sink.count(of: .cookDiscard) == 1)
    }

    @Test("I-16 Doubles come back bit for bit")
    func doubles() throws {
        let started = 1_700_000_000.123456
        let store = try makeStore()
        try store.startSession(recipeId: "tomato-pasta", servings: 2, swaps: [:], now: started)
        #expect(try store.session()?.startedAt == started)
        #expect(try store.session()?.touchedAt == started)

        store.testContext.insert(StoredTimer(
            stepPosition: 1,
            startedAt: 1.5,
            duration: 1000.5,
            endsAt: 1002,
            alarmId: nil
        ))
        try store.testContext.save()
        let timer = try #require(try store.session()?.timers.first)
        #expect(timer.times.duration == 1000.5)
        #expect(timer.times.startedAt == 1.5)
        #expect(timer.times.endsAt == 1002)
    }

    @Test("I-16 the swaps text round trips and is sorted on write")
    func swaps() throws {
        let store = try makeStore()
        try store.startSession(recipeId: "tomato-pasta", servings: 2, swaps: ["b": "x", "a": "y"], now: 0)
        let stored = try #require(try store.testContext.fetch(FetchDescriptor<StoredSession>()).first)
        #expect(stored.swapsText == "a=y;b=x")
        #expect(try store.session()?.swaps == ["a": "y", "b": "x"])
        #expect(SessionSwaps.encode([:]) == "")
        #expect(SessionSwaps.decode("") == [:])
        #expect(SessionSwaps.decode("a=b;c=d") == ["a": "b", "c": "d"])
        #expect(SessionSwaps.decode("a=b;a=c") == nil)
        #expect(SessionSwaps.decode("a=b;c") == nil)
        #expect(SessionSwaps.decode("=b") == nil)
        #expect(SessionSwaps.decode("a=") == nil)
    }
}
