import FoodSafeCore
import FoodSafeData
import FoodSafeFakes
import Foundation
import Testing
@testable import FoodSafeServices

// The ids of the generated cases (COOKING-TIMERS-AND-ALARMS §5.5).
private let a1 = "00000000-0000-4000-9000-000000000001"
private let a2 = "00000000-0000-4000-9000-000000000002"
private let a9 = "00000000-0000-4000-9000-000000000009"

struct TimerSetup: Sendable {
    let step: Int
    let endsAt: Double
    let alarmId: String?
}

struct SystemSetup: Sendable {
    let id: String
    let fireDate: Double?
}

/// One call that the coordinator makes to the alarm seam.
enum ExpectedCall: Sendable, Equatable {
    case request
    case cancel(String)
    case schedule(Double)
}

/// One row of COOKING-TIMERS-AND-ALARMS §5.5, as the table states it.
struct PlanCase: Sendable, CustomTestStringConvertible {
    let name: String
    let now: Double
    let timers: [TimerSetup]
    let system: [SystemSetup]
    let permission: PermissionState
    let requestedAnswer: PermissionState
    let expected: [ExpectedCall]
    let forgottenSteps: [Int]

    var testDescription: String { name }
}

private let planCases: [PlanCase] = [
    PlanCase(
        name: "#1 nothing running and nothing scheduled", now: 1000,
        timers: [],
        system: [],
        permission: .authorized, requestedAnswer: .authorized,
        expected: [], forgottenSteps: []
    ),
    PlanCase(
        name: "#2 a new timer gets an alarm at endsAt", now: 1000,
        timers: [TimerSetup(step: 2, endsAt: 1480, alarmId: nil)],
        system: [],
        permission: .authorized, requestedAnswer: .authorized,
        expected: [.schedule(1480)], forgottenSteps: []
    ),
    PlanCase(
        name: "#3 an alarm at endsAt needs no call", now: 1000,
        timers: [TimerSetup(step: 2, endsAt: 1480, alarmId: a1)],
        system: [SystemSetup(id: a1, fireDate: 1480)],
        permission: .authorized, requestedAnswer: .authorized,
        expected: [], forgottenSteps: []
    ),
    PlanCase(
        name: "#4 an alarm half a second off is in sync", now: 1000,
        timers: [TimerSetup(step: 2, endsAt: 1480, alarmId: a1)],
        system: [SystemSetup(id: a1, fireDate: 1480.5)],
        permission: .authorized, requestedAnswer: .authorized,
        expected: [], forgottenSteps: []
    ),
    PlanCase(
        name: "#5 an alarm one second late is stale", now: 1000,
        timers: [TimerSetup(step: 2, endsAt: 1480, alarmId: a1)],
        system: [SystemSetup(id: a1, fireDate: 1481)],
        permission: .authorized, requestedAnswer: .authorized,
        expected: [.cancel(a1), .schedule(1480)], forgottenSteps: []
    ),
    PlanCase(
        name: "#6 an alarm one second early is stale", now: 1000,
        timers: [TimerSetup(step: 2, endsAt: 1480, alarmId: a1)],
        system: [SystemSetup(id: a1, fireDate: 1479)],
        permission: .authorized, requestedAnswer: .authorized,
        expected: [.cancel(a1), .schedule(1480)], forgottenSteps: []
    ),
    PlanCase(
        name: "#7 one minute added: the old alarm is replaced", now: 1258,
        timers: [TimerSetup(step: 2, endsAt: 1540, alarmId: a1)],
        system: [SystemSetup(id: a1, fireDate: 1480)],
        permission: .authorized, requestedAnswer: .authorized,
        expected: [.cancel(a1), .schedule(1540)], forgottenSteps: []
    ),
    PlanCase(
        name: "#8 the alarm is gone from the system: scheduled again", now: 1000,
        timers: [TimerSetup(step: 2, endsAt: 1480, alarmId: a1)],
        system: [],
        permission: .authorized, requestedAnswer: .authorized,
        expected: [.schedule(1480)], forgottenSteps: []
    ),
    PlanCase(
        name: "#9 an alarm without a fixed date is replaced", now: 1000,
        timers: [TimerSetup(step: 2, endsAt: 1480, alarmId: a1)],
        system: [SystemSetup(id: a1, fireDate: nil)],
        permission: .authorized, requestedAnswer: .authorized,
        expected: [.cancel(a1), .schedule(1480)], forgottenSteps: []
    ),
    PlanCase(
        name: "#10 an alarm that no timer names is cancelled", now: 1000,
        timers: [],
        system: [SystemSetup(id: a9, fireDate: 2000)],
        permission: .authorized, requestedAnswer: .authorized,
        expected: [.cancel(a9)], forgottenSteps: []
    ),
    PlanCase(
        name: "#11 a finished timer whose alarm is gone forgets its alarm id", now: 1500,
        timers: [TimerSetup(step: 2, endsAt: 1480, alarmId: a1)],
        system: [],
        permission: .authorized, requestedAnswer: .authorized,
        expected: [], forgottenSteps: [2]
    ),
    PlanCase(
        name: "#12 a finished timer whose alarm is still there is left alone", now: 1500,
        timers: [TimerSetup(step: 2, endsAt: 1480, alarmId: a1)],
        system: [SystemSetup(id: a1, fireDate: 1480)],
        permission: .authorized, requestedAnswer: .authorized,
        expected: [], forgottenSteps: []
    ),
    PlanCase(
        name: "#13 a timer that ends exactly now is finished", now: 1480,
        timers: [TimerSetup(step: 2, endsAt: 1480, alarmId: nil)],
        system: [],
        permission: .authorized, requestedAnswer: .authorized,
        expected: [], forgottenSteps: []
    ),
    PlanCase(
        name: "#14 a timer that ends exactly now with a lost alarm forgets its alarm id", now: 1480,
        timers: [TimerSetup(step: 2, endsAt: 1480, alarmId: a1)],
        system: [],
        permission: .authorized, requestedAnswer: .authorized,
        expected: [], forgottenSteps: [2]
    ),
    PlanCase(
        name: "#15 half a second before the end the timer still runs", now: 1479.5,
        timers: [TimerSetup(step: 2, endsAt: 1480, alarmId: nil)],
        system: [],
        permission: .authorized, requestedAnswer: .authorized,
        expected: [.schedule(1480)], forgottenSteps: []
    ),
    PlanCase(
        name: "#16 two timers: one in sync, one new", now: 1000,
        timers: [TimerSetup(step: 2, endsAt: 1480, alarmId: a1), TimerSetup(step: 5, endsAt: 2200, alarmId: nil)],
        system: [SystemSetup(id: a1, fireDate: 1480)],
        permission: .authorized, requestedAnswer: .authorized,
        expected: [.schedule(2200)], forgottenSteps: []
    ),
    PlanCase(
        name: "#17 schedules are made in step order", now: 1000,
        timers: [TimerSetup(step: 5, endsAt: 2200, alarmId: nil), TimerSetup(step: 2, endsAt: 1480, alarmId: nil)],
        system: [],
        permission: .authorized, requestedAnswer: .authorized,
        expected: [.schedule(1480), .schedule(2200)], forgottenSteps: []
    ),
    PlanCase(
        name: "#18 cancels by id come before schedules", now: 1000,
        timers: [TimerSetup(step: 1, endsAt: 1300, alarmId: nil)],
        system: [SystemSetup(id: a9, fireDate: 5000), SystemSetup(id: a2, fireDate: 6000)],
        permission: .authorized, requestedAnswer: .authorized,
        expected: [.cancel(a2), .cancel(a9), .schedule(1300)], forgottenSteps: []
    ),
    PlanCase(
        name: "#19 two timers name one alarm: the lower step keeps it", now: 1000,
        timers: [TimerSetup(step: 2, endsAt: 1480, alarmId: a1), TimerSetup(step: 5, endsAt: 2200, alarmId: a1)],
        system: [SystemSetup(id: a1, fireDate: 1480)],
        permission: .authorized, requestedAnswer: .authorized,
        expected: [.schedule(2200)], forgottenSteps: []
    ),
    PlanCase(
        name: "#20 a finished and a running timer, both alarms in sync", now: 1500,
        timers: [TimerSetup(step: 2, endsAt: 1480, alarmId: a1), TimerSetup(step: 5, endsAt: 2200, alarmId: a2)],
        system: [SystemSetup(id: a1, fireDate: 1480), SystemSetup(id: a2, fireDate: 2200)],
        permission: .authorized, requestedAnswer: .authorized,
        expected: [], forgottenSteps: []
    ),
    PlanCase(
        name: "#21 two timers of one recipe", now: 1000,
        timers: [TimerSetup(step: 2, endsAt: 1300, alarmId: nil), TimerSetup(step: 3, endsAt: 2800, alarmId: nil)],
        system: [],
        permission: .authorized, requestedAnswer: .authorized,
        expected: [.schedule(1300), .schedule(2800)], forgottenSteps: []
    ),
    PlanCase(
        name: "#22 denied: nothing is scheduled", now: 1000,
        timers: [TimerSetup(step: 2, endsAt: 1480, alarmId: nil)],
        system: [],
        permission: .denied, requestedAnswer: .denied,
        expected: [], forgottenSteps: []
    ),
    PlanCase(
        name: "#23 denied: a stale alarm is cancelled and its alarm id forgotten", now: 1000,
        timers: [TimerSetup(step: 2, endsAt: 1540, alarmId: a1)],
        system: [SystemSetup(id: a1, fireDate: 1480)],
        permission: .denied, requestedAnswer: .denied,
        expected: [.cancel(a1)], forgottenSteps: [2]
    ),
    PlanCase(
        name: "#24 denied: cancels first, then forgets by step", now: 1000,
        timers: [TimerSetup(step: 5, endsAt: 2200, alarmId: a2), TimerSetup(step: 2, endsAt: 1540, alarmId: a1)],
        system: [SystemSetup(id: a1, fireDate: 1480), SystemSetup(id: a9, fireDate: 7000)],
        permission: .denied, requestedAnswer: .denied,
        expected: [.cancel(a1), .cancel(a9)], forgottenSteps: [2, 5]
    ),
    PlanCase(
        name: "#25 not asked yet: ask first, then schedule", now: 1000,
        timers: [TimerSetup(step: 2, endsAt: 1480, alarmId: nil)],
        system: [],
        permission: .notDetermined, requestedAnswer: .authorized,
        expected: [.request, .schedule(1480)], forgottenSteps: []
    ),
    PlanCase(
        name: "#26 not asked yet and nothing to schedule: no question", now: 1000,
        timers: [],
        system: [],
        permission: .notDetermined, requestedAnswer: .authorized,
        expected: [], forgottenSteps: []
    ),
    PlanCase(
        name: "#27 not asked yet and only a cancel: no question", now: 1000,
        timers: [],
        system: [SystemSetup(id: a9, fireDate: 2000)],
        permission: .notDetermined, requestedAnswer: .authorized,
        expected: [.cancel(a9)], forgottenSteps: []
    ),
]

@MainActor
@Suite("AlarmCoordinator")
struct AlarmCoordinatorTests {
    private struct Parts {
        let coordinator: AlarmCoordinator
        let store: KitchenStore
        let alarms: FakeAlarmService
        let sink: FakeEventSink
    }

    /// A store with the case's session, and a fake system in the case's state.
    private func make(_ planCase: PlanCase) async throws -> Parts {
        let store = try makeStore()
        try store.startSession(recipeId: "tomato-pasta", servings: 3, swaps: [:], now: 1000)
        for timer in planCase.timers {
            _ = try store.startTimer(step: timer.step, seconds: Int(timer.endsAt - 1000), now: 1000)
            if let alarmId = timer.alarmId {
                try store.setAlarmId(step: timer.step, alarmId)
            }
        }
        let alarms = FakeAlarmService(
            permission: planCase.permission,
            requestedAnswer: planCase.requestedAnswer,
            entries: planCase.system.map { SystemAlarmEntry(id: $0.id, fireDate: $0.fireDate, isAlerting: false) }
        )
        let sink = FakeEventSink()
        let coordinator = AlarmCoordinator(
            store: store,
            alarms: alarms,
            sink: sink,
            clock: FakeClock(now: planCase.now),
            content: TestContent.standard
        )
        return Parts(coordinator: coordinator, store: store, alarms: alarms, sink: sink)
    }

    /// The calls that the coordinator made to the alarm seam, as §5.5 writes them.
    private func observed(_ alarms: FakeAlarmService) async -> [ExpectedCall] {
        await alarms.calls.compactMap { call in
            switch call {
            case .requestAuthorization: ExpectedCall.request
            case let .cancel(id): ExpectedCall.cancel(id)
            case let .schedule(_, fireDate): ExpectedCall.schedule(fireDate)
            default: nil
            }
        }
    }

    @Test("COOKING-TIMERS §5.5 the plan is carried out in order", arguments: planCases)
    func plannerCases(_ planCase: PlanCase) async throws {
        let parts = try await make(planCase)
        await parts.coordinator.run()
        let calls = await observed(parts.alarms)
        #expect(calls == planCase.expected)
        let session = try parts.store.session()
        for step in planCase.forgottenSteps {
            guard let timer = session?.timers.first(where: { $0.stepPosition == step }) else {
                Issue.record("no timer at step \(step)")
                continue
            }
            #expect(timer.alarmId == nil, "step \(step)")
        }
    }

    @Test("B-22 the alarm title is the step title, a middle dot and the recipe title")
    func alarmTitle() async throws {
        let planCase = try #require(planCases.first { $0.name.hasPrefix("#5") })
        let parts = try await make(planCase)
        await parts.coordinator.run()
        let schedules = await parts.alarms.calls(of: .schedule)
        guard case let .schedule(title, fireDate) = schedules.first else {
            Issue.record("expected one schedule, got \(schedules)")
            return
        }
        #expect(title == "Cook the pasta · Tomato Pasta")
        #expect(fireDate == 1480)
    }

    @Test("COOKING-TIMERS §5.4 the plan after a carried-out plan is empty")
    func idempotent() async throws {
        let planCase = try #require(planCases.first { $0.name.hasPrefix("#5") })
        let parts = try await make(planCase)
        await parts.coordinator.run()
        let afterFirst = await observed(parts.alarms)
        await parts.coordinator.run()
        #expect(await observed(parts.alarms) == afterFirst)
        #expect(await parts.alarms.calls(of: .schedule).count == 1)
    }

    @Test("COOKING-TIMERS §5.3 a failing schedule does not stop the later ones")
    func failingSchedule() async throws {
        let parts = try await make(PlanCase(
            name: "two new timers", now: 1000,
            timers: [
                TimerSetup(step: 2, endsAt: 1480, alarmId: nil),
                TimerSetup(step: 5, endsAt: 2200, alarmId: nil),
            ],
            system: [],
            permission: .authorized, requestedAnswer: .authorized,
            expected: [], forgottenSteps: []
        ))
        await parts.alarms.fail(on: [.schedule])
        await parts.coordinator.run()
        #expect(await parts.alarms.calls(of: .schedule).count == 2)
        let session = try parts.store.session()
        #expect(session?.timers.allSatisfy { $0.alarmId == nil } == true)
        let schedules = await parts.sink.events(of: .alarmSchedule)
        #expect(schedules.map(\.detail) == ["FakeAlarmError:1", "FakeAlarmError:1"])
    }

    @Test("COOKING-TIMERS §5.3 a failing cancel does not stop the schedule")
    func failingCancel() async throws {
        let parts = try await make(PlanCase(
            name: "stale and unowned", now: 1000,
            timers: [TimerSetup(step: 2, endsAt: 1480, alarmId: a1)],
            system: [SystemSetup(id: a1, fireDate: 1400), SystemSetup(id: a9, fireDate: 7000)],
            permission: .authorized, requestedAnswer: .authorized,
            expected: [], forgottenSteps: []
        ))
        await parts.alarms.fail(on: [.cancel])
        await parts.coordinator.run()
        let calls = await observed(parts.alarms)
        #expect(calls == [.cancel(a1), .cancel(a9), .schedule(1480)])
        let cancels = await parts.sink.events(of: .alarmCancel)
        #expect(cancels.map(\.detail) == ["FakeAlarmError:1", "FakeAlarmError:1"])
    }

    @Test("COOKING-TIMERS §5.3 a refused permission drops the schedules and forgets the ids")
    func refusedPermission() async throws {
        let parts = try await make(PlanCase(
            name: "stale alarm and a refused ask", now: 1000,
            timers: [TimerSetup(step: 2, endsAt: 1480, alarmId: a1)],
            system: [SystemSetup(id: a1, fireDate: 1400)],
            permission: .notDetermined, requestedAnswer: .denied,
            expected: [], forgottenSteps: []
        ))
        await parts.coordinator.run()
        #expect(await observed(parts.alarms) == [.request, .cancel(a1)])
        let session = try parts.store.session()
        #expect(session?.timers.first?.alarmId == nil)
        let auth = await parts.sink.events(of: .alarmAuth)
        #expect(auth.map(\.detail) == ["denied"])
    }

    @Test("COOKING-TIMERS §5.3 a request that throws logs the state it reads")
    func requestThrows() async throws {
        let parts = try await make(PlanCase(
            name: "ask throws", now: 1000,
            timers: [TimerSetup(step: 2, endsAt: 1480, alarmId: nil)],
            system: [],
            permission: .notDetermined, requestedAnswer: .authorized,
            expected: [], forgottenSteps: []
        ))
        await parts.alarms.setRequestFails(true)
        await parts.coordinator.run()
        #expect(await observed(parts.alarms) == [.request])
        let auth = await parts.sink.events(of: .alarmAuth)
        #expect(auth.map(\.detail) == ["notDetermined"])
    }

    @Test("COOKING-TIMERS §5.4 two runs never overlap and the second trigger runs once more")
    func noOverlap() async throws {
        let parts = try await make(PlanCase(
            name: "one new timer", now: 1000,
            timers: [TimerSetup(step: 2, endsAt: 1480, alarmId: nil)],
            system: [],
            permission: .authorized, requestedAnswer: .authorized,
            expected: [], forgottenSteps: []
        ))
        await parts.alarms.setRecordScheduledAlarms(false)
        await parts.alarms.waitOnce(at: .schedule)

        let first = Task { await parts.coordinator.run() }
        await parts.alarms.waitUntilWaiting()
        await parts.coordinator.run()
        await parts.alarms.release()
        await first.value

        #expect(await parts.alarms.calls(of: .schedule).count == 2)
        #expect(await parts.alarms.overlapDetected == false)
    }

    @Test("COOKING-TIMERS §6 §8 an alarm still alerting after cancel is stopped")
    func stopAlerting() async throws {
        let parts = try await make(PlanCase(
            name: "alerting alarm", now: 1000,
            timers: [],
            system: [SystemSetup(id: a9, fireDate: 2000)],
            permission: .authorized, requestedAnswer: .authorized,
            expected: [], forgottenSteps: []
        ))
        await parts.alarms.setCancelLeavesEntries(true)
        await parts.alarms.setEntries([SystemAlarmEntry(id: a9, fireDate: 2000, isAlerting: true)])
        await parts.coordinator.run()
        #expect(await observed(parts.alarms) == [.cancel(a9)])
        #expect(await parts.alarms.calls(of: .stop) == [.stop(id: a9)])
    }

    @Test("COOKING-TIMERS §5.3 a timer that leaves during the run writes state.invalid")
    func timerLeavesDuringRun() async throws {
        let parts = try await make(PlanCase(
            name: "one new timer", now: 1000,
            timers: [TimerSetup(step: 2, endsAt: 1480, alarmId: nil)],
            system: [],
            permission: .authorized, requestedAnswer: .authorized,
            expected: [], forgottenSteps: []
        ))
        await parts.alarms.waitOnce(at: .schedule)
        let run = Task { await parts.coordinator.run() }
        await parts.alarms.waitUntilWaiting()
        try parts.store.removeTimer(step: 2, now: 1000)
        await parts.alarms.release()
        await run.value
        let invalid = await parts.sink.events(of: .stateInvalid)
        #expect(invalid.map(\.detail) == ["timer"])
    }

    @Test("D-121 a failed read of the system's alarms ends the run without planning")
    func entriesFailure() async throws {
        let parts = try await make(PlanCase(
            name: "stale alarm", now: 1000,
            timers: [TimerSetup(step: 2, endsAt: 1480, alarmId: a1)],
            system: [SystemSetup(id: a1, fireDate: 1400)],
            permission: .authorized, requestedAnswer: .authorized,
            expected: [], forgottenSteps: []
        ))
        await parts.alarms.setEntriesFail(true)
        await parts.coordinator.run()
        #expect(await observed(parts.alarms).isEmpty)
        let session = try parts.store.session()
        #expect(session?.timers.first?.alarmId == a1)
    }

    @Test("DATA-MODEL §4 a session whose recipe is gone writes state.invalid and ends the run")
    func missingRecipe() async throws {
        let store = try makeStore()
        try store.startSession(recipeId: "tomato-pasta", servings: 3, swaps: [:], now: 1000)
        let alarms = FakeAlarmService(
            entries: [SystemAlarmEntry(id: a9, fireDate: 2000, isAlerting: false)]
        )
        let sink = FakeEventSink()
        let coordinator = AlarmCoordinator(
            store: store,
            alarms: alarms,
            sink: sink,
            clock: FakeClock(now: 1000),
            content: ContentBundle(ingredients: [], recipes: [], clusters: [], factors: [])
        )
        await coordinator.run()
        #expect(await observed(alarms).isEmpty)
        let invalid = await sink.events(of: .stateInvalid)
        #expect(invalid.map(\.detail) == ["session"])
    }

    @Test("COOKING-TIMERS §5.4 three triggers during a run make one extra run")
    func triggersCoalesce() async throws {
        let parts = try await make(PlanCase(
            name: "one new timer", now: 1000,
            timers: [TimerSetup(step: 2, endsAt: 1480, alarmId: nil)],
            system: [],
            permission: .authorized, requestedAnswer: .authorized,
            expected: [], forgottenSteps: []
        ))
        await parts.alarms.setRecordScheduledAlarms(false)
        await parts.alarms.waitOnce(at: .schedule)

        let run = Task { await parts.coordinator.run() }
        await parts.alarms.waitUntilWaiting()
        await parts.coordinator.trigger()
        await parts.coordinator.trigger()
        await parts.coordinator.trigger()
        await parts.alarms.release()
        await run.value
        // One run for the first trigger and one for the three that came in
        // between, not four.
        #expect(await parts.alarms.calls(of: .schedule).count == 2)
    }
}
