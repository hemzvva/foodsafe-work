/// A timer as the alarm plan sees it (B-22).
public struct PlannedTimer: Sendable, Equatable {
    /// The step's place in the recipe, counted from 1.
    public let stepPosition: Int
    public let endsAt: Double
    /// The alarm the timer carries, lower-case text, or nil.
    public let alarmId: String?
    public let title: String

    public init(stepPosition: Int, endsAt: Double, alarmId: String?, title: String) {
        self.stepPosition = stepPosition
        self.endsAt = endsAt
        self.alarmId = alarmId
        self.title = title
    }
}

/// An alarm the system holds.
public struct SystemAlarm: Sendable, Equatable {
    public let id: String
    /// nil when the alarm has no fixed date.
    public let fireDate: Double?

    public init(id: String, fireDate: Double?) {
        self.id = id
        self.fireDate = fireDate
    }
}

/// One call of the plan. The plan performs no call itself.
public enum AlarmCall: Sendable, Equatable {
    case requestAuthorization
    case cancel(id: String)
    case forget(stepPosition: Int)
    case schedule(stepPosition: Int, fireDate: Double, title: String)
}

/// B-22: the calls that make the system's alarms equal the running timers.
public enum AlarmPlanner {
    /// The plan, in the fixed order: request, cancel by id, forget by step, schedule by step.
    public static func plan(
        timers: [PlannedTimer],
        now: Double,
        system: [SystemAlarm],
        authorization: PermissionState
    ) -> [AlarmCall] {
        var byId: [String: SystemAlarm] = [:]
        for alarm in system where byId[alarm.id] == nil {
            byId[alarm.id] = alarm
        }
        var owned = Set<String>()
        var cancels = Set<String>()
        var forgets: [Int] = []
        var schedules: [AlarmCall] = []

        for timer in timers.sorted(by: { $0.stepPosition < $1.stepPosition }) {
            var alarm: SystemAlarm?
            if let alarmId = timer.alarmId, !owned.contains(alarmId), let held = byId[alarmId] {
                owned.insert(alarmId)
                alarm = held
            }
            // A timer that ends exactly now is finished.
            if timer.endsAt <= now {
                if timer.alarmId != nil, alarm == nil {
                    forgets.append(timer.stepPosition)
                }
                continue
            }
            if let alarm, let fireDate = alarm.fireDate,
               abs(fireDate - timer.endsAt) < Double(Policy.alarmSyncToleranceSeconds) {
                continue
            }
            if let alarm {
                cancels.insert(alarm.id)
            }
            if authorization == .denied {
                if timer.alarmId != nil {
                    forgets.append(timer.stepPosition)
                }
            } else {
                schedules.append(.schedule(stepPosition: timer.stepPosition, fireDate: timer.endsAt, title: timer.title))
            }
        }

        for alarm in system where !owned.contains(alarm.id) {
            cancels.insert(alarm.id)
        }

        var plan: [AlarmCall] = []
        if authorization == .notDetermined, !schedules.isEmpty {
            plan.append(.requestAuthorization)
        }
        plan += cancels.sorted().map { .cancel(id: $0) }
        plan += forgets.sorted().map { .forget(stepPosition: $0) }
        return plan + schedules
    }
}
