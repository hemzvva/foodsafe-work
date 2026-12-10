import FoodSafeCore
import FoodSafeFakes
import Foundation
import Testing
@testable import FoodSafeServices

@Suite("DiagnosticsStore")
struct DiagnosticsTests {
    private func names(in folder: URL) throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted()
    }

    @Test("FIELD-QUALITY §8.5 crash=2 and hang=1 save one file and write both events in order")
    func savesFileAndEvents() async throws {
        let folder = try temporaryFolder("diagnostics-save")
        let sink = FakeEventSink()
        let store = DiagnosticsStore(folder: folder, clock: { 1000 }, sink: sink)
        let json = Data("payload".utf8)
        await store.save(DiagnosticArrival(json: json, crash: 2, hang: 1, cpu: 0, disk: 0))

        #expect(try names(in: folder) == ["diag-1000-1.json"])
        #expect(await sink.events.map(\.code) == [.diagReceived, .diagReceived])
        #expect(await sink.events.map(\.detail) == ["crash=2", "hang=1"])
        #expect(try Data(contentsOf: folder.appending(path: "diag-1000-1.json")) == json)
    }

    @Test("FIELD-QUALITY §8.5 an arrival of four zeros saves nothing and writes nothing")
    func zeros() async throws {
        let folder = try temporaryFolder("diagnostics-zeros")
        let sink = FakeEventSink()
        let store = DiagnosticsStore(folder: folder, clock: { 1000 }, sink: sink)
        await store.save(DiagnosticArrival(json: Data(), crash: 0, hang: 0, cpu: 0, disk: 0))
        #expect(try names(in: folder).isEmpty)
        #expect(await sink.events.isEmpty)
    }

    @Test("FIELD-QUALITY §3.5 arrivals in one second count up in the name")
    func sameSecond() async throws {
        let folder = try temporaryFolder("diagnostics-second")
        let store = DiagnosticsStore(folder: folder, clock: { 1000 }, sink: FakeEventSink())
        await store.save(DiagnosticArrival(json: Data("a".utf8), crash: 1, hang: 0, cpu: 0, disk: 0))
        await store.save(DiagnosticArrival(json: Data("b".utf8), crash: 0, hang: 1, cpu: 0, disk: 0))
        #expect(try names(in: folder) == ["diag-1000-1.json", "diag-1000-2.json"])
    }

    @Test("FIELD-QUALITY §8.6 the folder keeps the newest files that a report could attach")
    func prune() async throws {
        let folder = try temporaryFolder("diagnostics-prune")
        try Data(repeating: 0, count: 50).write(to: folder.appending(path: "diag-100-1.json"))
        try Data(repeating: 0, count: 100_000).write(to: folder.appending(path: "diag-101-1.json"))
        try Data(repeating: 0, count: 200_000).write(to: folder.appending(path: "diag-102-1.json"))
        let store = DiagnosticsStore(folder: folder, clock: { 200 }, sink: FakeEventSink())
        await store.save(DiagnosticArrival(json: Data(repeating: 0, count: 100), crash: 1, hang: 0, cpu: 0, disk: 0))
        #expect(try names(in: folder) == ["diag-102-1.json", "diag-200-1.json"])
        #expect(await store.sizes() == [100, 200_000])
    }

    @Test("FIELD-QUALITY §3.5 a file with another name is ignored")
    func ignoresOtherNames() async throws {
        let folder = try temporaryFolder("diagnostics-names")
        try Data(repeating: 0, count: 10).write(to: folder.appending(path: "notes.txt"))
        try Data(repeating: 0, count: 20).write(to: folder.appending(path: "diag-x-1.json"))
        try Data(repeating: 0, count: 30).write(to: folder.appending(path: "diag-5-2.json"))
        let store = DiagnosticsStore(folder: folder, clock: { 0 }, sink: FakeEventSink())
        #expect(await store.sizes() == [30])
    }
}
