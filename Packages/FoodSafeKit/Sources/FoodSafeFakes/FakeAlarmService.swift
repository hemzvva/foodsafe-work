#if DEBUG
import FoodSafeCore
import FoodSafeServices
import Foundation

/// A failure of the fake alarm system, with a stable domain and code so a test
/// can check the event detail.
public struct FakeAlarmError: Error, CustomNSError, Equatable, Sendable {
    public let code: Int

    public init(code: Int = 1) {
        self.code = code
    }

    public static var errorDomain: String { "FakeAlarmError" }
    public var errorCode: Int { code }
    public var errorUserInfo: [String: Any] { [:] }
}

/// The alarm seam for tests: records every call in order, can fail a kind of
/// call, can wait once until the test releases it, and reports the permission
/// as one of the three words (TESTING §4).
public actor FakeAlarmService: AlarmService {
    /// One call, as it happened.
    public enum Call: Sendable, Equatable {
        case authorization
        case requestAuthorization
        case entries
        case schedule(title: String, fireDate: Double)
        case cancel(id: String)
        case stop(id: String)
    }

    /// The kind of a call, for failing and waiting.
    public enum CallKind: Sendable, Hashable {
        case authorization
        case requestAuthorization
        case entries
        case schedule
        case cancel
        case stop
    }

    public private(set) var calls: [Call] = []
    public private(set) var systemEntries: [SystemAlarmEntry] = []
    public private(set) var permission: PermissionState
    public private(set) var requestedAnswer: PermissionState

    /// Whether a schedule adds its alarm to `entries`, as the system would. A
    /// test of two runs turns it off so the second run has work again.
    public var recordScheduledAlarms = true
    /// Whether a cancel leaves its alarm in `entries` (the alerting alarm that
    /// cancel does not end, COOKING-TIMERS-AND-ALARMS §8).
    public var cancelLeavesEntries = false
    /// The ids that schedule returns, in order; a counter makes them after.
    public var scheduledIds: [String] = []
    /// Whether the permission request throws.
    public var requestFails = false
    /// Whether the system's alarm list cannot be read.
    public var entriesFail = false
    /// Set when a call entered while another was waiting: two runs overlapped.
    public private(set) var overlapDetected = false

    private var failKinds: Set<CallKind> = []
    private var waitOnce: CallKind?
    private var waiting: CheckedContinuation<Void, Never>?
    private var waitStarted: CheckedContinuation<Void, Never>?
    private var updateContinuation: AsyncStream<AlarmUpdate>.Continuation?
    private var idCounter = 0

    public init(
        permission: PermissionState = .authorized,
        requestedAnswer: PermissionState = .authorized,
        entries: [SystemAlarmEntry] = []
    ) {
        self.permission = permission
        self.requestedAnswer = requestedAnswer
        self.systemEntries = entries
    }

    public func setPermission(_ value: PermissionState) {
        permission = value
    }

    public func setRequestedAnswer(_ value: PermissionState) {
        requestedAnswer = value
    }

    public func setEntries(_ value: [SystemAlarmEntry]) {
        systemEntries = value
    }

    public func setRecordScheduledAlarms(_ value: Bool) {
        recordScheduledAlarms = value
    }

    public func setCancelLeavesEntries(_ value: Bool) {
        cancelLeavesEntries = value
    }

    public func setRequestFails(_ value: Bool) {
        requestFails = value
    }

    public func setEntriesFail(_ value: Bool) {
        entriesFail = value
    }

    /// Makes these kinds of call throw.
    public func fail(on kinds: Set<CallKind>) {
        failKinds = kinds
    }

    /// Makes the next call of this kind wait until `release`.
    public func waitOnce(at kind: CallKind) {
        waitOnce = kind
    }

    public func authorization() async -> PermissionState {
        await enter(.authorization)
        calls.append(.authorization)
        return permission
    }

    public func requestAuthorization() async throws -> PermissionState {
        await enter(.requestAuthorization)
        calls.append(.requestAuthorization)
        if requestFails { throw FakeAlarmError() }
        permission = requestedAnswer
        return requestedAnswer
    }

    public func entries() async -> [SystemAlarmEntry]? {
        await enter(.entries)
        calls.append(.entries)
        return entriesFail ? nil : systemEntries
    }

    public func schedule(title: String, fireDate: Double) async throws -> String {
        await enter(.schedule)
        calls.append(.schedule(title: title, fireDate: fireDate))
        if failKinds.contains(.schedule) { throw FakeAlarmError() }
        let id = nextId()
        if recordScheduledAlarms {
            systemEntries.append(SystemAlarmEntry(id: id, fireDate: fireDate, isAlerting: false))
        }
        return id
    }

    public func cancel(id: String) async throws {
        await enter(.cancel)
        calls.append(.cancel(id: id))
        if failKinds.contains(.cancel) { throw FakeAlarmError() }
        if !cancelLeavesEntries {
            systemEntries.removeAll { $0.id == id }
        }
    }

    public func stop(id: String) async throws {
        await enter(.stop)
        calls.append(.stop(id: id))
        if failKinds.contains(.stop) { throw FakeAlarmError() }
        systemEntries.removeAll { $0.id == id }
    }

    public func updates() async -> AsyncStream<AlarmUpdate> {
        let (stream, continuation) = AsyncStream.makeStream(of: AlarmUpdate.self)
        updateContinuation = continuation
        return stream
    }

    /// Emits one update, as the system would after a change.
    public func emit(_ update: AlarmUpdate) {
        updateContinuation?.yield(update)
    }

    /// The calls of one kind, in order.
    public func calls(of kind: CallKind) -> [Call] {
        calls.filter { call in
            switch (kind, call) {
            case (.authorization, .authorization), (.requestAuthorization, .requestAuthorization),
                 (.entries, .entries), (.schedule, .schedule), (.cancel, .cancel), (.stop, .stop):
                true
            default:
                false
            }
        }
    }

    /// Waits until a call is waiting, so a test can run a second trigger
    /// meanwhile.
    public func waitUntilWaiting() async {
        if waiting != nil { return }
        await withCheckedContinuation { waitStarted = $0 }
    }

    /// Lets the waiting call go on.
    public func release() {
        let continuation = waiting
        waiting = nil
        continuation?.resume()
    }

    private func enter(_ kind: CallKind) async {
        if waiting != nil { overlapDetected = true }
        guard waitOnce == kind else { return }
        waitOnce = nil
        let started = waitStarted
        waitStarted = nil
        started?.resume()
        await withCheckedContinuation { waiting = $0 }
    }

    private func nextId() -> String {
        if !scheduledIds.isEmpty { return scheduledIds.removeFirst() }
        idCounter += 1
        let digits = String(idCounter)
        let suffix = String(repeating: "0", count: max(0, 12 - digits.count)) + digits
        return "00000000-0000-4000-9000-\(suffix)"
    }
}
#endif
