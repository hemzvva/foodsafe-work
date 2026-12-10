import FoodSafeCore
import FoodSafeData
import FoodSafeFakes
import Foundation
import Testing
@testable import FoodSafeServices

@MainActor
@Suite("Field log")
struct FieldLogTests {
    /// The codes that need no stored data: the digest, the diagnostics and the
    /// mail words.
    @Test("FIELD-QUALITY §4 the digest, diagnostic and mail codes are found in the log")
    func provokesCodesWithoutAStore() async throws {
        let folder = try temporaryFolder("field-log-plain")
        let log = EventLogStore(folder: folder, clock: { 0 })

        let scheduler = FakeNotificationScheduler()
        let digest = UserNotificationsDigest(scheduler: scheduler, sink: log)
        _ = await digest.authorization()
        await digest.replace(
            rows: [testRow("Milk", expiry: testDay)],
            today: testDay,
            nowMinute: 600,
            reminderMinute: 1080,
            enabled: true
        )

        let diagnostics = DiagnosticsStore(folder: folder.appending(path: "Diagnostics"), clock: { 0 }, sink: log)
        await diagnostics.save(DiagnosticArrival(json: Data("x".utf8), crash: 2, hang: 0, cpu: 0, disk: 0))

        for raw in 0...3 {
            await log.record(.reportMail, MailResult(composeRawValue: raw).rawValue)
        }

        let lines = await log.lines()
        for suffix in [
            "digest.auth authorized",
            "digest.schedule n=1",
            "diag.received crash=2",
            "report.mail cancelled",
            "report.mail saved",
            "report.mail sent",
            "report.mail failed",
        ] {
            #expect(lines.contains { $0.hasSuffix(suffix) }, "\(suffix)")
        }
    }

    /// The alarm codes, through the real log: one plan asks, cancels and
    /// schedules.
    @Test("FIELD-QUALITY §4 the alarm codes are found in the log")
    func provokesAlarmCodes() async throws {
        let folder = try temporaryFolder("field-log-alarms")
        let log = EventLogStore(folder: folder, clock: { 0 })

        let store = try makeStore()
        try store.startSession(recipeId: "tomato-pasta", servings: 3, swaps: [:], now: 1000)
        _ = try store.startTimer(step: 2, seconds: 480, now: 1000)
        let alarms = FakeAlarmService(
            permission: .notDetermined,
            requestedAnswer: .authorized,
            entries: [SystemAlarmEntry(id: "00000000-0000-4000-9000-000000000009", fireDate: 2000, isAlerting: false)]
        )
        let coordinator = AlarmCoordinator(
            store: store,
            alarms: alarms,
            sink: log,
            clock: FakeClock(now: 1000),
            content: TestContent.standard
        )
        await coordinator.run()

        let lines = await log.lines()
        for suffix in ["alarm.auth authorized", "alarm.cancel ok", "alarm.schedule ok"] {
            #expect(lines.contains { $0.hasSuffix(suffix) }, "\(suffix)")
        }
    }
}
