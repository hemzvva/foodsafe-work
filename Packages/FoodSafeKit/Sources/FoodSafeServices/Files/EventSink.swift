import FoodSafeCore

/// The one way an event leaves a layer (FIELD-QUALITY §4).
///
/// The real sink is `EventLogStore`; a test uses a fake that records what it
/// received. The event codes are Core's closed list, so a code outside it
/// cannot be written (B-26).
public protocol EventSink: Sendable {
    /// Records one event with its detail, which may be empty.
    func record(_ code: EventCode, _ detail: String) async
}

extension EventSink {
    /// Records one event that has no detail.
    public func record(_ code: EventCode) async {
        await record(code, "")
    }
}
