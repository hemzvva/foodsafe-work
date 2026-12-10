import FoodSafeCore
import Foundation

/// The real clock: `Date()` and the phone's calendar, the only place that
/// reads either (C-6, ARCHITECTURE §4).
public struct SystemClock: AppClock {
    private let dayCalendar: DayCalendar

    /// A clock of the phone, or of the day calendar given (a test gives its
    /// own time zone).
    public init(dayCalendar: DayCalendar = DayCalendar()) {
        self.dayCalendar = dayCalendar
    }

    public func now() -> Double {
        Date().timeIntervalSince1970
    }

    public func today() -> CalendarDay {
        dayCalendar.day(for: now())
    }

    /// The day-change notice of the system, turned into a stream that a model
    /// can await (R-00-7).
    public func dayChanges() -> AsyncStream<Void> {
        let center = NotificationCenter.default
        return AsyncStream { continuation in
            let task = Task {
                for await _ in center.notifications(named: .NSCalendarDayChanged) {
                    continuation.yield(())
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}
