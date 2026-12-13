import FoodSafeCore
import FoodSafeData
import Foundation

/// Carries out the alarm plan of COOKING-TIMERS-AND-ALARMS §5 against the store
/// and the system.
///
/// One actor, so two runs never overlap (§5.4): a trigger that arrives while a
/// run is going marks the work as pending, and the run that holds the actor
/// runs once more with fresh inputs when it ends, however many triggers came
/// in between. The plan itself is Core's `AlarmPlanner`; this type makes the
/// calls in the order the plan gives and logs each one (§5.3).
public actor AlarmCoordinator: AlarmRunning {
    private let store: KitchenStore
    private let alarms: any AlarmService
    private let sink: any EventSink
    private let clock: any AppClock
    private let content: ContentBundle

    private var isRunning = false
    private var hasPendingWork = false
    private var updatesTask: Task<Void, Never>?

    public init(
        store: KitchenStore,
        alarms: any AlarmService,
        sink: any EventSink,
        clock: any AppClock,
        content: ContentBundle
    ) {
        self.store = store
        self.alarms = alarms
        self.sink = sink
        self.clock = clock
        self.content = content
    }

    /// Starts the listener on the system's update streams: each emission marks
    /// the work and the run loop carries it out (§5.4). The app holds the
    /// coordinator for its whole run.
    public func start() async {
        guard updatesTask == nil else { return }
        let updates = await alarms.updates()
        updatesTask = Task {
            for await _ in updates {
                self.trigger()
            }
        }
    }

    /// Stops the listener; a run already going finishes.
    public func stop() {
        updatesTask?.cancel()
        updatesTask = nil
    }

    /// A trigger: marks the work as pending and starts the one run loop when
    /// nothing runs. A trigger that arrives while a run is going only marks it,
    /// so however many arrive, one more run follows (§5.4).
    public func trigger() {
        hasPendingWork = true
        guard !isRunning else { return }
        isRunning = true
        Task { await self.runLoop() }
    }

    /// Runs the plan, or marks one more run when a run is already going.
    public func run() async {
        if isRunning {
            hasPendingWork = true
            return
        }
        isRunning = true
        await runLoop()
    }

    /// The one run loop: repeats while a trigger arrived during the last run.
    private func runLoop() async {
        repeat {
            hasPendingWork = false
            await performRun()
        } while hasPendingWork
        isRunning = false
    }

    private func performRun() async {
        let now = clock.now()
        let session: SessionRecord?
        do {
            session = try await store.session()
        } catch {
            // The store sent store.open.fail with the failure (DATA-MODEL §6);
            // with no session there is nothing to plan, and the alarms are left
            // as they are until the store reads again.
            return
        }
        guard let entries = await alarms.entries() else {
            // A failed read of the system's alarms is not an empty list: the
            // plan would treat every running timer as unowned and overwrite its
            // alarm id (D-121). The next trigger reads again.
            return
        }
        let authorization = await alarms.authorization()

        var timers: [PlannedTimer] = []
        if let session {
            guard let recipe = content.recipe(session.recipeId) else {
                // A session whose recipe left the content breaks I-16
                // (DATA-MODEL §4): a plan with no timers would cancel every
                // alarm as unowned, so the run ends instead.
                await sink.record(.stateInvalid, StateCheck.session.rawValue)
                return
            }
            for timer in session.timers {
                let stepTitle = recipe.steps.indices.contains(timer.stepPosition - 1)
                    ? recipe.steps[timer.stepPosition - 1].title
                    : ""
                timers.append(PlannedTimer(
                    stepPosition: timer.stepPosition,
                    endsAt: timer.times.endsAt,
                    alarmId: timer.alarmId,
                    title: Timers.alarmTitle(stepTitle: stepTitle, recipeTitle: recipe.title)
                ))
            }
        }

        let plan = AlarmPlanner.plan(
            timers: timers,
            now: now,
            system: entries.map { SystemAlarm(id: $0.id, fireDate: $0.fireDate) },
            authorization: authorization
        )

        var cancelled: Set<String> = []
        var schedulesDropped = false
        for call in plan {
            switch call {
            case .requestAuthorization:
                do {
                    let answer = try await alarms.requestAuthorization()
                    await sink.record(.alarmAuth, answer.rawValue)
                    schedulesDropped = answer != .authorized
                } catch {
                    // The word is read from the state, as §6 says.
                    let state = await alarms.authorization()
                    await sink.record(.alarmAuth, state.rawValue)
                    schedulesDropped = true
                }
            case let .cancel(id):
                cancelled.insert(id)
                do {
                    try await alarms.cancel(id: id)
                    await sink.record(.alarmCancel, "ok")
                } catch {
                    await sink.record(.alarmCancel, Self.detail(of: error))
                }
            case let .forget(stepPosition):
                await storeAlarmId(nil, step: stepPosition)
            case let .schedule(stepPosition, fireDate, title):
                if schedulesDropped {
                    await storeAlarmId(nil, step: stepPosition)
                    continue
                }
                do {
                    let id = try await alarms.schedule(title: title, fireDate: fireDate)
                    await sink.record(.alarmSchedule, "ok")
                    await storeAlarmId(id, step: stepPosition)
                } catch {
                    await sink.record(.alarmSchedule, Self.detail(of: error))
                    await storeAlarmId(nil, step: stepPosition)
                }
            }
        }

        // An alarm that is still alerting after its cancel is stopped (§6,
        // §8: whether cancel alone ends an alerting alarm is not known yet).
        if !cancelled.isEmpty, let after = await alarms.entries() {
            for entry in after where cancelled.contains(entry.id) && entry.isAlerting {
                do {
                    try await alarms.stop(id: entry.id)
                } catch {
                    await sink.record(.alarmCancel, Self.detail(of: error))
                }
            }
        }
    }

    /// Stores the alarm id of a timer, or nil when it was cancelled.
    private func storeAlarmId(_ id: String?, step: Int) async {
        do {
            try await store.setAlarmId(step: step, id)
        } catch let error as WriteError where error == .notFound {
            // The timer left between the plan and the write (Cancel timer, End
            // cooking): a state the rules exclude, with the safe branch.
            await sink.record(.stateInvalid, StateCheck.timer.rawValue)
        } catch {
            // The store sent store.save.fail with its operation and error
            // (DATA-MODEL §6); the next plan repairs the alarm.
        }
    }

    /// `domain:code`, as the alarm events carry it (COOKING-TIMERS §6, B-26).
    private static func detail(of error: Error) -> String {
        let nsError = error as NSError
        return "\(nsError.domain):\(nsError.code)"
    }
}
