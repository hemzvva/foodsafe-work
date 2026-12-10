import FoodSafeCore
import Foundation
import UserNotifications

/// The daily reminder over UserNotifications (ARCHITECTURE §4, B-17).
///
/// The set is Core's `DailyReminder.requests`, one request for each day that
/// has something to say. It is replaced as a whole: every pending request whose
/// id starts with `digest-` is removed, then the new set is added. A request
/// fires on its day at the reminder minute, in the phone's calendar and time
/// zone, because its trigger is a set of date components.
public struct UserNotificationsDigest: DigestService {
    /// The prefix that marks a request of the reminder; B-17 writes the id of
    /// a day as `digest-2026-04-18`.
    public static let identifierPrefix = "digest-"

    private let scheduler: any NotificationScheduling
    private let sink: any EventSink

    /// The real digest, logging each read and each replacement.
    public init(sink: any EventSink) {
        self.init(scheduler: UNNotificationScheduler(), sink: sink)
    }

    init(scheduler: any NotificationScheduling, sink: any EventSink) {
        self.scheduler = scheduler
        self.sink = sink
    }

    public func authorization() async -> PermissionState? {
        let status = await scheduler.authorizationStatus()
        let word = PermissionState(notification: status)
        await sink.record(.digestAuth, word?.rawValue ?? "unknown")
        return word
    }

    public func requestAuthorization() async -> PermissionState {
        do {
            try await scheduler.requestAuthorization()
        } catch {
            // A failed ask leaves the state as it was; the word read below is
            // the truth the caller gets, and nothing is promised.
        }
        let status = await scheduler.authorizationStatus()
        let word = PermissionState(notification: status) ?? .denied
        await sink.record(.digestAuth, word.rawValue)
        return word
    }

    public func replace(
        rows: [Row],
        today: CalendarDay,
        nowMinute: Int,
        reminderMinute: Int,
        enabled: Bool
    ) async {
        let requests = enabled
            ? DailyReminder.requests(rows: rows, today: today, nowMinute: nowMinute, reminderMinute: reminderMinute)
            : []
        let minute = min(max(reminderMinute, 0), 1439)
        let pending = await scheduler.pendingIdentifiers()
        await scheduler.removePending(identifiers: pending.filter { $0.hasPrefix(Self.identifierPrefix) })
        var added = 0
        for request in requests {
            // The day travels in the identifier (CORE-API §4.7); a request of
            // another shape is not ours to schedule.
            guard let day = Self.day(of: request) else { continue }
            do {
                try await scheduler.add(
                    identifier: request.identifier,
                    title: request.title,
                    body: request.body,
                    dateComponents: Self.components(day: day, minute: minute)
                )
                added += 1
            } catch {
                await sink.record(.digestSchedule, Self.detail(of: error))
                return
            }
        }
        await sink.record(.digestSchedule, "n=\(added)")
    }

    private static func day(of request: DigestRequest) -> CalendarDay? {
        CalendarDay(iso: String(request.identifier.dropFirst(identifierPrefix.count)))
    }

    /// The trigger of a request: its day at the reminder minute, as fields that
    /// the system calendar resolves on the phone.
    private static func components(day: CalendarDay, minute: Int) -> DateComponents {
        var components = DateComponents()
        components.year = day.year
        components.month = day.month
        components.day = day.day
        components.hour = minute / 60
        components.minute = minute % 60
        return components
    }

    private static func detail(of error: Error) -> String {
        let nsError = error as NSError
        return "\(nsError.domain):\(nsError.code)"
    }
}
