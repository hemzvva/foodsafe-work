import FoodSafeCore

/// The app's clock (C-6): the only way a model learns the time or the day.
///
/// A model never reads `Date()` or the calendar itself. A test supplies a
/// fake whose time and day it sets, and emits a day change when it wants one.
public protocol AppClock: Sendable {
    /// Seconds since 1970, as the system clock counts them.
    func now() -> Double

    /// The day on the phone's calendar and time zone, at `now`.
    func today() -> CalendarDay

    /// Emits when the calendar day changes while the app is open (R-00-7,
    /// E-08). The stream ends when its listener is cancelled.
    func dayChanges() -> AsyncStream<Void>
}
