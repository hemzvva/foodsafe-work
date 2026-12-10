import FoodSafeCore
import Foundation
import Testing
@testable import FoodSafeServices

@Suite("EventLogStore")
struct EventLogStoreTests {
    @Test("B-26 205 events leave the newest 200 lines, oldest first")
    func keepsNewest() async throws {
        let folder = try temporaryFolder("event-log-keep")
        let store = EventLogStore(folder: folder, clock: { 0 })
        for index in 0..<205 {
            await store.record(.appLaunch, "n=\(index)")
        }
        let lines = await store.lines()
        #expect(lines.count == 200)
        #expect(lines.first?.hasSuffix("app.launch n=5") == true)
        #expect(lines.last?.hasSuffix("app.launch n=204") == true)
        // Newest last: the details climb.
        let details = lines.compactMap { line in
            line.split(separator: " ").last.map(String.init)
        }
        #expect(details == (5..<205).map { "n=\($0)" })
    }

    @Test("B-26 a clock at 0 writes 1970-01-01T00:00:00Z")
    func epochZero() async throws {
        let folder = try temporaryFolder("event-log-epoch")
        let store = EventLogStore(folder: folder, clock: { 0 })
        await store.record(.alarmAuth, "denied")
        let lines = await store.lines()
        #expect(lines == ["1970-01-01T00:00:00Z alarm.auth denied"])
    }

    @Test("FIELD-QUALITY §1.5 an unwritable log is ignored")
    func unwritable() async throws {
        let folder = try temporaryFolder("event-log-unwritable")
        // A file where the folder should be: every write fails.
        let file = folder.appending(path: "blocker", directoryHint: .notDirectory)
        try Data().write(to: file)
        let store = EventLogStore(folder: file, clock: { 0 })
        await store.record(.appLaunch, "")
        #expect(await store.lines().isEmpty)
    }

    @Test("B-26 a line of the file is read back as it was written")
    func roundTrip() async throws {
        let folder = try temporaryFolder("event-log-round-trip")
        let store = EventLogStore(folder: folder, clock: { 1_000 })
        await store.record(.timerFinish, "2")
        await store.record(.alarmSchedule, "ok")
        let lines = await store.lines()
        #expect(lines == [
            "1970-01-01T00:16:40Z timer.finish 2",
            "1970-01-01T00:16:40Z alarm.schedule ok",
        ])
        #expect(await store.fileURL.lastPathComponent == "events.log")
    }
}
