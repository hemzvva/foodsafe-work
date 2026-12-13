import FoodSafeCore
import Foundation
import UserNotifications

/// The daily reminder over UserNotifications (ARCHITECTURE §4, B-17).
///
/// The set is Core's `DailyReminder.requests`, one request for each day that
/// has something to say. It is replaced as a whole: every pending request is
/// removed (the app owns the notification centre and the reminder is its only
/// request kind), then the new set is added. A request fires on its day at the
/// reminder minute, in the phone's calendar, because its trigger is a set of
/// date components.
public struct UserNotificationsDigest: DigestService {
    private let scheduler: any NotificationScheduling
    private let calendar: DayCalendar
    private let sink: any EventSink

    /// The real digest, logging each read and each replacement.
    public init(calendar: DayCalendar = DayCalendar(), sink: any EventSink) {
        self.init(scheduler: UNNotificationScheduler(), calendar: calendar, sink: sink)
    }

    init(scheduler: any NotificationScheduling, calendar: DayCalendar = DayCalendar(), sink: any EventSink) {
        self.scheduler = scheduler
        self.calendar = calendar
        self.sink = sink
    }

    public func authorization() async -> PermissionState? {
        let status = await scheduler.authorizationStatus()
        let word = PermissionState(notification: status)
        await sink.record(.digestAuth, word?.rawValue ?? "unknown")
        return word
    }

    public func requestAuthorization() async -> PermissionState? {
        do {
            try await scheduler.requestAuthorization()
        } catch {
            // The ask failed. Its error is the event's detail instead of being
            // dropped, and the state below is what the caller gets.
            let status = await scheduler.authorizationStatus()
            await sink.record(.digestAuth, Self.detail(of: error))
            return PermissionState(notification: status)
        }
        let status = await scheduler.authorizationStatus()
        let word = PermissionState(notification: status)
        await sink.record(.digestAuth, word?.rawValue ?? "unknown")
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
        await scheduler.removePending(identifiers: pending)
        var added = 0
        for request in requests {
            // The day travels at the end of the identifier (CORE-API §4.7); a
            // request of another shape is not ours to schedule.
            guard let day = Self.day(of: request) else { continue }
            do {
                try await scheduler.add(
                    identifier: request.identifier,
                    title: request.title,
                    body: request.body,
                    dateComponents: calendar.triggerComponents(for: day, minute: minute)
                )
                added += 1
            } catch {
                await sink.record(.digestSchedule, Self.detail(of: error))
                return
            }
        }
        await sink.record(.digestSchedule, "n=\(added)")
    }

    /// The day of a request: CORE-API §4.7 writes the id as `digest-2026-04-18`,
    /// so the last ten scalars are the ISO day.
    private static func day(of request: DigestRequest) -> CalendarDay? {
        CalendarDay(iso: String(request.identifier.suffix(10)))
    }

    private static func detail(of error: Error) -> String {
        let nsError = error as NSError
        return "\(nsError.domain):\(nsError.code)"
    }
}
