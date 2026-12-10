#if DEBUG
import FoodSafeServices
import Foundation
import os

/// The diagnostics source for tests: counts its starts and emits arrivals that
/// the test builds.
public final class FakeDiagnosticsSource: DiagnosticsSource, Sendable {
    private let onArrival: @Sendable (DiagnosticArrival) -> Void
    private let starts: OSAllocatedUnfairLock<Int>

    public init(onArrival: @escaping @Sendable (DiagnosticArrival) -> Void) {
        self.onArrival = onArrival
        starts = OSAllocatedUnfairLock(initialState: 0)
    }

    public func start() {
        starts.withLock { $0 += 1 }
    }

    /// How many times the app started it.
    public var startCount: Int {
        starts.withLock { $0 }
    }

    /// Delivers one arrival, as MetricKit would.
    public func emit(_ arrival: DiagnosticArrival) {
        onArrival(arrival)
    }
}
#endif
