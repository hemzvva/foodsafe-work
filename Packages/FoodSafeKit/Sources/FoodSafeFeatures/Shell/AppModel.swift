import FoodSafeCore
import FoodSafeServices
import Observation

/// The app-wide values that every surface shares: the day, refreshed when the
/// app becomes active and when the calendar day changes (ARCHITECTURE §3, R-00-7).
@MainActor
@Observable
public final class AppModel {
    /// The day of the phone's calendar at the last refresh.
    public private(set) var today: CalendarDay
    private let clock: any AppClock

    public init(clock: any AppClock) {
        self.clock = clock
        today = clock.today()
    }

    /// Reads the day again after activation or a day change (E-08).
    public func refreshToday() {
        today = clock.today()
    }
}
