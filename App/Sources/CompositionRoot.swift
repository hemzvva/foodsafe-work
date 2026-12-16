import FoodSafeCore
import FoodSafeData
import FoodSafeFeatures
import FoodSafeServices
import Foundation
import SwiftUI

#if DEBUG
import FoodSafeFakes
#endif

#if canImport(SwiftData)
import SwiftData
#endif

#if canImport(UIKit)
import UIKit
#endif

/// What the launch sequence talks to, made by `CompositionRoot` from the real
/// services or from the fakes of a UI-test launch (ARCHITECTURE §5, §7).
@MainActor
struct LaunchEnvironment {
    let clock: any AppClock
    let sink: any EventSink
    let logLines: @Sendable () async -> [String]
    let digest: any DigestService
    let calendar: DayCalendar
    let diagnosticsSource: any DiagnosticsSource
    let contentLoader: () throws(ContentError) -> ContentBundle
    let storeOpener: (ContentBundle) throws -> KitchenStore
    let makeAlarmRunner: (KitchenStore, ContentBundle) -> any AlarmRunning
    let timeText: (Int) -> String
    let openSettings: @MainActor () -> Void
}

/// Builds the app's parts: the real services, or under `#if DEBUG` the fakes
/// and the in-memory store of a UI-test launch (ARCHITECTURE §5, §7).
@MainActor
final class CompositionRoot {
    let haptics: any Haptics
    /// Kept for the whole run: MetricKit delivers through it (FIELD-QUALITY §5).
    let diagnosticsSource: any DiagnosticsSource
    /// The cooking screen's idle-timer switch (S-07, D-X-89).
    let screenAwake: any ScreenAwake
    let environment: LaunchEnvironment

    init(arguments: [String] = ProcessInfo.processInfo.arguments, bundle: Bundle = .main) {
        var clock: any AppClock = SystemClock()
        #if DEBUG
        let debug = DebugLaunch(arguments: arguments)
        if debug.isUITest {
            clock = FakeClock()
        }
        #endif

        let appClock: any AppClock = clock
        let log = EventLogStore(clock: { Self.epoch(appClock.now()) })
        let calendar = DayCalendar()
        let diagnosticsStore = DiagnosticsStore(clock: { Self.epoch(appClock.now()) }, sink: log)

        var alarms: any AlarmService
        #if canImport(AlarmKit)
        alarms = AlarmKitService(tint: FSPalette.greenDeep.color)
        #else
        alarms = NoSystemAlarms()
        #endif
        var digest: any DigestService = UserNotificationsDigest(calendar: calendar, sink: log)
        var haptics: any Haptics = SystemHaptics()
        var screenAwake: any ScreenAwake = SystemScreenAwake()
        var diagnosticsSource: any DiagnosticsSource = MetricKitDiagnosticsSource { arrival in
            Task { await diagnosticsStore.save(arrival) }
        }
        var makeAlarmRunner: (KitchenStore, ContentBundle) -> any AlarmRunning = { store, content in
            AlarmCoordinator(store: store, alarms: alarms, sink: log, clock: appClock, content: content)
        }
        var storeOpener: (ContentBundle) throws -> KitchenStore = { content in
            try KitchenStore.open(
                content: content,
                sink: { code, detail in Task { await log.record(code, detail) } }
            )
        }

        #if DEBUG
        if debug.isUITest {
            alarms = FakeAlarmService()
            digest = FakeDigestService(permission: .authorized)
            haptics = FakeHaptics()
            screenAwake = FakeScreenAwake()
            diagnosticsSource = FakeDiagnosticsSource { arrival in
                Task { await diagnosticsStore.save(arrival) }
            }
            makeAlarmRunner = { _, _ in FakeAlarmRunner() }
            storeOpener = { content in
                try Self.openDebugStore(content: content, kitchen: debug.kitchen, clock: clock, log: log)
            }
        }
        #endif

        self.haptics = haptics
        self.screenAwake = screenAwake
        self.diagnosticsSource = diagnosticsSource
        let contentLoader: () throws(ContentError) -> ContentBundle = {
            try Self.loadContent(from: bundle)
        }
        environment = LaunchEnvironment(
            clock: clock,
            sink: log,
            logLines: { await log.lines() },
            digest: digest,
            calendar: calendar,
            diagnosticsSource: diagnosticsSource,
            contentLoader: contentLoader,
            storeOpener: storeOpener,
            makeAlarmRunner: makeAlarmRunner,
            timeText: { Self.timeText(minute: $0) },
            openSettings: { Self.openAppSettings() }
        )
    }

    /// The bundled content, decoded and checked once at launch
    /// (ARCHITECTURE §3, §5 step 2).
    static func loadContent(from bundle: Bundle) throws(ContentError) -> ContentBundle {
        guard let url = bundle.url(forResource: "content", withExtension: "json") else {
            throw ContentError.unreadable("content.json")
        }
        guard let data = try? Data(contentsOf: url) else {
            throw ContentError.unreadable("content.json")
        }
        return try ContentBundle.decode(data)
    }

    /// The phone's short time of a minute of the day, such as `6:00 PM`, for
    /// the reminder line of S-14 (B-17).
    static func timeText(minute: Int) -> String {
        let minute = min(max(minute, 0), 1439)
        var components = DateComponents()
        components.hour = minute / 60
        components.minute = minute % 60
        guard let date = Calendar.current.date(from: components) else {
            return "\(minute / 60):\(minute % 60)"
        }
        return date.formatted(date: .omitted, time: .shortened)
    }

    /// The app's page in the Settings app (E-09).
    static func openAppSettings() {
        #if canImport(UIKit)
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        Task { _ = await UIApplication.shared.open(url) }
        #endif
    }

    /// Whole seconds of an instant, never a trap on a bad clock (C-8).
    nonisolated static func epoch(_ now: Double) -> Int {
        guard now.isFinite else { return 0 }
        return Int(min(max(now, 0), Double(Int.max / 2)))
    }

    #if DEBUG
    /// Opens the in-memory store of a UI-test launch and fills it with the
    /// kitchen named by `-FoodSafeKitchen` (ARCHITECTURE §7).
    static func openDebugStore(
        content: ContentBundle,
        kitchen: String,
        clock: any AppClock,
        log: EventLogStore
    ) throws -> KitchenStore {
        let rows = try DebugKitchen.rows(named: kitchen)
        let ids = DebugIds(rows.map(\.id))
        let store = try KitchenStore.open(
            content: content,
            sink: { code, detail in Task { await log.record(code, detail) } },
            makeId: { ids.next() },
            makeContainer: {
                try ModelContainer(
                    for: Schema(versionedSchema: FoodSafeSchemaV1.self),
                    migrationPlan: FoodSafeMigrationPlan.self,
                    configurations: ModelConfiguration(
                        "FoodSafeUITest",
                        isStoredInMemoryOnly: true,
                        groupContainer: .none
                    )
                )
            }
        )
        try DebugKitchen.seed(store, content: content, rows: rows, kitchen: kitchen, clock: clock)
        return store
    }
    #endif
}

#if !canImport(AlarmKit)
/// The alarm seam on an SDK that has no AlarmKit (a local build with an older
/// Xcode only; the app's system is iOS 26.1, where `AlarmKitService` is used).
/// Nothing can ring, and the permission reads as denied.
struct NoSystemAlarms: AlarmService {
    func authorization() async -> PermissionState { .denied }
    func requestAuthorization() async throws -> PermissionState { .denied }
    func entries() async -> [SystemAlarmEntry]? { [] }
    func schedule(title: String, fireDate: Double) async throws -> String {
        throw AlarmServiceError.invalidId(title)
    }
    func cancel(id: String) async throws {}
    func stop(id: String) async throws {}
    func updates() async -> AsyncStream<AlarmUpdate> { AsyncStream { $0.finish() } }
}
#endif
