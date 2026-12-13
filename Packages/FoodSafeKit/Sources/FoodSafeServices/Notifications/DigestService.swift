import FoodSafeCore

/// The daily reminder's system side (ARCHITECTURE §4, B-17): the notification
/// permission, and the whole set of requests replaced at once.
///
/// The set of requests is Core's `DailyReminder.requests`; the real type is
/// `UserNotificationsDigest`.
public protocol DigestService: Sendable {
    /// The notification permission as one of the three words of B-22, or nil
    /// for a state that is none of them (provisional, ephemeral).
    func authorization() async -> PermissionState?

    /// Asks for the notification permission and returns the answer; nil when
    /// the state is not one of the three words (provisional, ephemeral).
    func requestAuthorization() async -> PermissionState?

    /// Replaces every pending request of the reminder with the plan of B-17
    /// for these inputs, as a whole. With the reminder off the set is empty.
    func replace(
        rows: [Row],
        today: CalendarDay,
        nowMinute: Int,
        reminderMinute: Int,
        enabled: Bool
    ) async
}
