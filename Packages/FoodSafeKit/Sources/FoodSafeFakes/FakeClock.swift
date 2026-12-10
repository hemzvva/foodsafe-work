#if DEBUG
import FoodSafeCore
import FoodSafeServices
import Foundation
import os

/// A clock whose time and day a test sets, and whose day changes it emits.
public final class FakeClock: AppClock, Sendable {
    private struct State {
        var now: Double
        var today: CalendarDay
        var continuation: AsyncStream<Void>.Continuation?
    }

    private let state: OSAllocatedUnfairLock<State>

    /// A clock at `now` on `today` (2026-04-18 by default, the fixed test day).
    public init(now: Double = 1_776_470_400, today: CalendarDay = CalendarDay(dayNumber: 20_561)) {
        state = OSAllocatedUnfairLock(initialState: State(now: now, today: today))
    }

    /// Moves the clock; the day follows when it is given.
    public func set(now: Double, today: CalendarDay? = nil) {
        state.withLock { value in
            value.now = now
            if let today { value.today = today }
        }
    }

    public func now() -> Double {
        state.withLock { $0.now }
    }

    public func today() -> CalendarDay {
        state.withLock { $0.today }
    }

    /// The stream of day changes; the last listener receives them.
    public func dayChanges() -> AsyncStream<Void> {
        AsyncStream { continuation in
            state.withLock { $0.continuation = continuation }
        }
    }

    /// Emits one day change to the last listener.
    public func emitDayChange() {
        let continuation = state.withLock { $0.continuation }
        continuation?.yield(())
    }
}
#endif
