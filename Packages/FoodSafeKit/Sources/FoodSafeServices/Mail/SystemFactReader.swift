import FoodSafeCore
import FoodSafeData
import Foundation
import UserNotifications

#if canImport(UIKit)
import UIKit
#endif

/// The real fact reader: each line of the report read from the system in its
/// own small function (FIELD-QUALITY §3.3).
///
/// Every read returns an optional and none throws; where the system gives
/// nothing, the report prints `unknown` (B-25). The values that only the screen
/// knows arrive as arguments.
public struct SystemFactReader: FactReader {
    private let calendar: DayCalendar
    private let clock: any AppClock
    private let store: KitchenStore?
    private let alarms: any AlarmService
    private let mail: any MailService
    private let log: EventLogStore
    private let diagnostics: DiagnosticsStore
    private let channel: ReportChannel?
    private let notifications: @Sendable () async -> PermissionState?

    /// A reader over the app's parts.
    ///
    /// `store` is nil when the store did not open; `channel` is the value read
    /// once at launch (a debug build is always `development`); `notifications`
    /// reads the notification permission and a test gives its own.
    public init(
        calendar: DayCalendar,
        clock: any AppClock,
        store: KitchenStore?,
        alarms: any AlarmService,
        mail: any MailService,
        log: EventLogStore,
        diagnostics: DiagnosticsStore,
        channel: ReportChannel? = nil,
        notifications: @escaping @Sendable () async -> PermissionState? = {
            let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
            return PermissionState(notification: status)
        }
    ) {
        self.calendar = calendar
        self.clock = clock
        self.store = store
        self.alarms = alarms
        self.mail = mail
        self.log = log
        self.diagnostics = diagnostics
        self.notifications = notifications
        #if DEBUG
        self.channel = .development
        #else
        self.channel = channel
        #endif
    }

    public func collect(note: String?, textSize: String?, reduceMotion: Bool?) async -> ReportRecord {
        var record = ReportRecord()
        record.appVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        record.build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String
        record.channel = channel
        record.deviceModel = Self.machine()
        record.osVersion = await Self.systemVersion()
        record.osBuild = Self.systemBuild()
        record.calendar = calendar.identifier
        record.tzOffsetMinutes = calendar.offsetMinutes(for: clock.now())
        record.notifications = await notifications()
        record.alarms = await alarms.authorization()
        record.reminderMinute = await reminderMinute()
        record.textSize = textSize
        record.reduceMotion = reduceMotion
        record.lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        record.freeMB = Self.freeMB()
        if let store {
            record.items = await store.rowCount()
        }
        if await mail.canSendMail() {
            record.diagnosticSizes = await diagnostics.sizes()
        }
        record.eventLines = await log.lines()
        record.note = note
        return record
    }

    /// `nil` when the reminder is off, `-1` when the settings cannot be read:
    /// `nil` prints `off`, and `-1` prints `unknown` (DATA-MODEL §8).
    private func reminderMinute() async -> Int? {
        guard let store else { return -1 }
        do {
            let settings = try await store.settings()
            return settings.reminderEnabled ? settings.reminderMinute : nil
        } catch {
            return -1
        }
    }

    /// `uname`'s machine field, such as `iPhone16,2` (§3.3, `confirm`).
    private static func machine() -> String? {
        var value = utsname()
        guard uname(&value) == 0 else { return nil }
        return withUnsafeBytes(of: &value.machine) { bytes in
            String(decoding: bytes.prefix { $0 != 0 }, as: UTF8.self)
        }
    }

    private static func systemVersion() async -> String? {
        #if canImport(UIKit)
        return await MainActor.run { UIDevice.current.systemVersion }
        #else
        return ProcessInfo.processInfo.operatingSystemVersionString
        #endif
    }

    /// The build from `kern.osversion` (§3.3, `confirm`).
    private static func systemBuild() -> String? {
        var size = 0
        guard sysctlbyname("kern.osversion", nil, &size, nil, 0) == 0, size > 0 else { return nil }
        var bytes = [UInt8](repeating: 0, count: size)
        guard sysctlbyname("kern.osversion", &bytes, &size, nil, 0) == 0 else { return nil }
        return String(decoding: bytes.prefix { $0 != 0 }, as: UTF8.self)
    }

    /// The free space of the home volume in whole megabytes, rounded down
    /// (§3.3). A negative value reaches Core, which prints `unknown`.
    private static func freeMB() -> Int? {
        guard let values = try? URL.homeDirectory.resourceValues(
            forKeys: [.volumeAvailableCapacityForImportantUsageKey]
        ), let capacity = values.volumeAvailableCapacityForImportantUsage else { return nil }
        return Int(capacity / 1_000_000)
    }
}
