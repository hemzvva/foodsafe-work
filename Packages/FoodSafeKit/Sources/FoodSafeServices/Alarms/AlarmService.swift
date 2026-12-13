import FoodSafeCore

/// An alarm the system holds, as the plan and the stop rule need it
/// (COOKING-TIMERS-AND-ALARMS §5.1, §8).
public struct SystemAlarmEntry: Sendable, Equatable {
    /// The alarm's id, lower-case UUID text.
    public let id: String
    /// Its fixed fire date in seconds since 1970, or nil when it has none.
    public let fireDate: Double?
    /// Whether it is alerting now (the state that `cancel` may not end, §8).
    public let isAlerting: Bool

    public init(id: String, fireDate: Double?, isAlerting: Bool) {
        self.id = id
        self.fireDate = fireDate
        self.isAlerting = isAlerting
    }
}

/// What made the system's alarm state change; each one triggers a plan
/// (COOKING-TIMERS-AND-ALARMS §5.4).
public enum AlarmUpdate: Sendable, Equatable {
    case alarms
    case authorization
}

/// The alarm seam (ARCHITECTURE §4): permission, schedule, cancel, stop, the
/// alarms the system holds and the update streams. The real type is
/// `AlarmKitService`; the plan that decides the calls is Core's
/// `AlarmPlanner`, and `AlarmCoordinator` carries them out.
public protocol AlarmService: Sendable {
    /// The alarm permission as one of the three words of B-22.
    func authorization() async -> PermissionState

    /// Asks for the alarm permission and returns the answer.
    func requestAuthorization() async throws -> PermissionState

    /// Every alarm of the app that the system holds, with its state; nil when
    /// the system's list could not be read.
    ///
    /// A failed read is not an empty list: the plan would treat every running
    /// timer as unowned, schedule a duplicate and overwrite its id, and the
    /// real alarm would never be cancelled (D-121).
    func entries() async -> [SystemAlarmEntry]?

    /// Schedules one alert-only alarm at a fixed date and returns its
    /// lower-case id (COOKING-TIMERS-AND-ALARMS §4).
    func schedule(title: String, fireDate: Double) async throws -> String

    /// Cancels the alarm with this lower-case id.
    func cancel(id: String) async throws

    /// Stops an alarm that is still alerting after a cancel (§8).
    func stop(id: String) async throws

    /// Emits when the system's alarms or the permission change (§5.4).
    func updates() async -> AsyncStream<AlarmUpdate>
}

/// A call of the alarm seam with an id that is not a lower-case UUID.
public enum AlarmServiceError: Error, Equatable, Sendable {
    case invalidId(String)
}
