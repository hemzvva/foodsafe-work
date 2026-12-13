#if DEBUG
import FoodSafeCore
import FoodSafeServices

/// The daily reminder seam for tests: records every call, reports a settable
/// permission and a settable answer to the request.
public actor FakeDigestService: DigestService {
    /// What the caller asked the reminder to schedule.
    public struct ReplaceInputs: Sendable, Equatable {
        public let rows: [Row]
        public let today: CalendarDay
        public let nowMinute: Int
        public let reminderMinute: Int
        public let enabled: Bool
    }

    public enum Call: Sendable, Equatable {
        case authorization
        case requestAuthorization
        case replace(ReplaceInputs)
    }

    public private(set) var calls: [Call] = []
    public private(set) var permission: PermissionState?
    public private(set) var requestedAnswer: PermissionState

    public init(permission: PermissionState? = .authorized, requestedAnswer: PermissionState = .authorized) {
        self.permission = permission
        self.requestedAnswer = requestedAnswer
    }

    public func setPermission(_ value: PermissionState?) {
        permission = value
    }

    public func setRequestedAnswer(_ value: PermissionState) {
        requestedAnswer = value
    }

    public func authorization() async -> PermissionState? {
        calls.append(.authorization)
        return permission
    }

    public func requestAuthorization() async -> PermissionState? {
        calls.append(.requestAuthorization)
        permission = requestedAnswer
        return requestedAnswer
    }

    public func replace(
        rows: [Row],
        today: CalendarDay,
        nowMinute: Int,
        reminderMinute: Int,
        enabled: Bool
    ) async {
        calls.append(.replace(ReplaceInputs(
            rows: rows,
            today: today,
            nowMinute: nowMinute,
            reminderMinute: reminderMinute,
            enabled: enabled
        )))
    }
}
#endif
