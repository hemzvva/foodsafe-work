#if DEBUG
import FoodSafeServices

/// The alarm runner for tests: records every call in order.
public actor FakeAlarmRunner: AlarmRunning {
    public enum Call: Sendable, Equatable {
        case run
        case start
        case stop
    }

    public private(set) var calls: [Call] = []

    public init() {}

    public func run() async {
        calls.append(.run)
    }

    public func start() async {
        calls.append(.start)
    }

    public func stop() async {
        calls.append(.stop)
    }
}
#endif
