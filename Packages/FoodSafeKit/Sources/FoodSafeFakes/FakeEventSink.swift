#if DEBUG
import FoodSafeCore
import FoodSafeServices

/// One event as the fake sink recorded it.
public struct RecordedEvent: Sendable, Equatable {
    public let code: EventCode
    public let detail: String
}

/// Records every event it receives, in order.
public actor FakeEventSink: EventSink {
    public private(set) var events: [RecordedEvent] = []

    public init() {}

    public func record(_ code: EventCode, _ detail: String) {
        events.append(RecordedEvent(code: code, detail: detail))
    }

    /// The events of one code, in order.
    public func events(of code: EventCode) -> [RecordedEvent] {
        events.filter { $0.code == code }
    }
}
#endif
