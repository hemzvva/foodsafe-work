import FoodSafeCore
import FoodSafeData
import FoodSafeFakes
import FoodSafeServices
import Foundation
import os
import SwiftData
import Testing

/// The fakes and the small store that the Features tests share.
@MainActor
enum FeatureSupport {
    /// The kit's catalog C1, read from the repository that holds the package.
    static func content() throws -> ContentBundle {
        try ContentBundle.decode(try KitFiles.data("03-ENGINEERING/fixtures/c1.json"))
    }

    /// The fixed day of the specs: 2026-04-18 at 09:00 UTC.
    static func clock() -> FakeClock {
        FakeClock()
    }

    /// The phone calendar of a test: Gregorian, UTC.
    static func calendar() -> DayCalendar {
        var calendar = Calendar(identifier: .gregorian)
        if let utc = TimeZone(secondsFromGMT: 0) { calendar.timeZone = utc }
        return DayCalendar(calendar: calendar)
    }

    /// An in-memory store over C1, with a synchronous event recorder and a
    /// commit that can be made to fail.
    static func store(
        content: ContentBundle? = nil,
        recorder: EventRecorder = EventRecorder(),
        commit: CommitBox = CommitBox()
    ) throws -> KitchenStore {
        let bundle = try content ?? Self.content()
        return try KitchenStore.open(
            content: bundle,
            sink: { code, detail in recorder.record(code, detail) },
            makeId: {
                commit.nextId()
            },
            commit: { context in
                if commit.fails { throw NSError(domain: "test", code: 42) }
                try context.save()
            },
            makeContainer: {
                try ModelContainer(
                    for: Schema(versionedSchema: FoodSafeSchemaV1.self),
                    migrationPlan: FoodSafeMigrationPlan.self,
                    configurations: ModelConfiguration("FeatureTests", isStoredInMemoryOnly: true, groupContainer: .none)
                )
            }
        )
    }
}

/// Records the store's events in order; Sendable because the sink is.
final class EventRecorder: Sendable {
    private let lines = OSAllocatedUnfairLock(initialState: [(code: EventCode, detail: String)]())

    func record(_ code: EventCode, _ detail: String) {
        lines.withLock { $0.append((code, detail)) }
    }

    var events: [(code: EventCode, detail: String)] {
        lines.withLock { $0 }
    }

    func count(of code: EventCode) -> Int {
        events.filter { $0.code == code }.count
    }
}

/// The knobs that the store's closures read: a failed commit and the id counter.
final class CommitBox: Sendable {
    private struct State {
        var fails = false
        var counter = 0
    }

    private let state = OSAllocatedUnfairLock(initialState: State())

    var fails: Bool {
        get { state.withLock { $0.fails } }
        set { state.withLock { $0.fails = newValue } }
    }

    /// A lower-case UUID of the shape I-11 accepts, from the counter.
    func nextId() -> String {
        state.withLock { value in
            value.counter += 1
            let digits = String(value.counter)
            return "00000000-0000-4000-8000-" + String(repeating: "0", count: max(0, 12 - digits.count)) + digits
        }
    }
}
