import FoodSafeCore
import FoodSafeData
import FoodSafeFakes
import Foundation
import Testing
@testable import FoodSafeServices

@MainActor
@Suite("SystemFactReader")
struct FactReaderTests {
    private func utcPlusOne() throws -> DayCalendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(secondsFromGMT: 3600))
        return DayCalendar(calendar: calendar)
    }

    private func makeLog(_ name: String) throws -> EventLogStore {
        EventLogStore(folder: try temporaryFolder(name), clock: { 0 })
    }

    @Test("FIELD-QUALITY §3.3 each fact is read from its part")
    func readsFacts() async throws {
        let store = try makeStore()
        for index in 1...3 {
            _ = try store.add(RowDraft(
                ingredientId: nil, name: "Item \(index)", quantity: 1, unit: .g,
                zone: .pantry, expiry: CalendarDay(dayNumber: 20_000), isEstimate: false, notes: ""
            ), at: 0)
        }
        try store.setReminder(enabled: true, minute: 1080)

        let log = try makeLog("facts-log")
        await log.record(.appLaunch, "")
        await log.record(.alarmAuth, "denied")

        let diagnosticsFolder = try temporaryFolder("facts-diagnostics")
        let diagnostics = DiagnosticsStore(folder: diagnosticsFolder, clock: { 0 }, sink: FakeEventSink())
        await diagnostics.save(DiagnosticArrival(json: Data(repeating: 0, count: 10), crash: 1, hang: 0, cpu: 0, disk: 0))

        let reader = SystemFactReader(
            calendar: try utcPlusOne(),
            clock: FakeClock(now: 1_776_506_400),
            store: store,
            alarms: FakeAlarmService(permission: .denied),
            mail: FakeMailService(canSend: true),
            log: log,
            diagnostics: diagnostics,
            notifications: { .authorized }
        )
        let record = await reader.collect(note: "The timer did not ring.", textSize: "large", reduceMotion: true)

        #expect(record.items == 3)
        #expect(record.reminderMinute == 1080)
        #expect(record.eventLines.count == 2)
        #expect(record.diagnosticSizes == [10])
        #expect(record.textSize == "large")
        #expect(record.reduceMotion == true)
        #expect(record.calendar == "gregorian")
        #expect(record.tzOffsetMinutes == 60)
        #expect(record.alarms == .denied)
        #expect(record.notifications == .authorized)
        #expect(record.channel == .development)
        #expect(record.deviceModel != nil)
        #expect(record.note == "The timer did not ring.")
    }

    @Test("DATA-MODEL §8 no store reads Reminder and Items as unknown")
    func noStore() async throws {
        let reader = SystemFactReader(
            calendar: try utcPlusOne(),
            clock: FakeClock(),
            store: nil,
            alarms: FakeAlarmService(),
            mail: FakeMailService(canSend: false),
            log: try makeLog("facts-no-store"),
            diagnostics: DiagnosticsStore(
                folder: try temporaryFolder("facts-no-store"),
                clock: { 0 },
                sink: FakeEventSink()
            ),
            notifications: { nil }
        )
        let record = await reader.collect(note: nil, textSize: nil, reduceMotion: nil)
        #expect(record.items == nil)
        #expect(record.reminderMinute == -1)

        let text = ProblemReport.build(record)
        #expect(text.contains("\nReminder: unknown\n"))
        #expect(text.contains("\nItems: unknown\n"))
        #expect(text.contains("Diagnostics: none"))
        #expect(text.contains("Events: 0"))
        #expect(text.contains("Notifications: unknown"))
        #expect(text.contains("Alarms: authorized"))
    }

    @Test("B-25 the reminder off reads off, not unknown")
    func reminderOff() async throws {
        let store = try makeStore()
        try store.setReminder(enabled: false, minute: 1080)
        let reader = SystemFactReader(
            calendar: try utcPlusOne(),
            clock: FakeClock(),
            store: store,
            alarms: FakeAlarmService(),
            mail: FakeMailService(),
            log: try makeLog("facts-reminder-off"),
            diagnostics: DiagnosticsStore(
                folder: try temporaryFolder("facts-reminder-off"),
                clock: { 0 },
                sink: FakeEventSink()
            ),
            notifications: { nil }
        )
        let record = await reader.collect(note: nil, textSize: nil, reduceMotion: nil)
        #expect(record.reminderMinute == nil)
        #expect(ProblemReport.build(record).contains("\nReminder: off\n"))
    }

    @Test("S-19 R-19-2 no mail means no diagnostic sizes")
    func noMailNoDiagnostics() async throws {
        let folder = try temporaryFolder("facts-no-mail")
        let diagnostics = DiagnosticsStore(folder: folder, clock: { 0 }, sink: FakeEventSink())
        await diagnostics.save(DiagnosticArrival(json: Data(repeating: 1, count: 5), crash: 1, hang: 0, cpu: 0, disk: 0))
        let reader = SystemFactReader(
            calendar: try utcPlusOne(),
            clock: FakeClock(),
            store: nil,
            alarms: FakeAlarmService(),
            mail: FakeMailService(canSend: false),
            log: try makeLog("facts-no-mail"),
            diagnostics: diagnostics,
            notifications: { nil }
        )
        let record = await reader.collect(note: nil, textSize: nil, reduceMotion: nil)
        #expect(record.diagnosticSizes.isEmpty)
    }
}
