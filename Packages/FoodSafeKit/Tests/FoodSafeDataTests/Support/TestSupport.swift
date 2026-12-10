import FoodSafeCore
@testable import FoodSafeData
import Foundation
import os
import SwiftData
import Testing

/// Records every event that the store sends, in order.
///
/// The sink is `@Sendable`, so the recorder is a `Sendable` final class whose
/// state sits behind an unfair lock instead of the main actor.
final class RecordingSink: Sendable {
    private let storage = OSAllocatedUnfairLock(initialState: [(code: EventCode, detail: String)]())

    func record(_ code: EventCode, _ detail: String) {
        storage.withLock { $0.append((code, detail)) }
    }

    var events: [(code: EventCode, detail: String)] {
        storage.withLock { $0 }
    }

    var codes: [EventCode] { events.map(\.code) }
    var details: [String] { events.map(\.detail) }

    func count(of code: EventCode) -> Int {
        events.filter { $0.code == code }.count
    }
}

/// The mutable knobs of a test store: a counting id, a commit that can fail,
/// and the number of commits that succeeded.
@MainActor
final class StoreBox {
    private(set) var counter = 0
    private(set) var commitCount = 0
    var failCommit = false

    func makeId() -> String {
        counter += 1
        return testUUID(counter)
    }

    func noteCommit() {
        commitCount += 1
    }
}

/// A lower-case UUID of the shape that I-11 accepts, from a number.
func testUUID(_ number: Int) -> String {
    let digits = String(number)
    let suffix = String(repeating: "0", count: max(0, 12 - digits.count)) + digits
    return "00000000-0000-4000-8000-\(suffix)"
}

/// A decimal from ASCII digits, whatever the test machine's locale.
func dec(_ text: String) throws -> Decimal {
    try #require(Decimal(string: text, locale: Locale(identifier: "en_US_POSIX")))
}

/// A day in the middle of the range, for tests that only need a day.
let someDay = CalendarDay(dayNumber: 20_000)

/// A draft with every field defaulted.
func draft(
    ingredientId: String? = nil,
    name: String = "Item",
    quantity: Decimal = 1,
    unit: MeasureUnit = .g,
    zone: StorageZone = .pantry,
    expiry: CalendarDay = CalendarDay(dayNumber: 20_000),
    isEstimate: Bool = false,
    notes: String = ""
) -> RowDraft {
    RowDraft(
        ingredientId: ingredientId,
        name: name,
        quantity: quantity,
        unit: unit,
        zone: zone,
        expiry: expiry,
        isEstimate: isEstimate,
        notes: notes
    )
}

/// An in-memory store with a recording sink and a controllable commit.
@MainActor
func makeStore(
    content: ContentBundle = TestContent.standard,
    sink: RecordingSink = RecordingSink(),
    box: StoreBox = StoreBox(),
    makeId: (() -> String)? = nil,
    container: ModelContainer? = nil
) throws -> KitchenStore {
    try KitchenStore.open(
        content: content,
        sink: { code, detail in sink.record(code, detail) },
        makeId: makeId ?? { box.makeId() },
        commit: { context in
            if box.failCommit { throw NSError(domain: "test", code: 42) }
            try context.save()
            box.noteCommit()
        },
        makeContainer: {
            if let container { return container }
            return try ModelContainer(
                for: Schema(versionedSchema: FoodSafeSchemaV1.self),
                migrationPlan: FoodSafeMigrationPlan.self,
                configurations: ModelConfiguration("FoodSafeDataTests", isStoredInMemoryOnly: true, groupContainer: .none)
            )
        }
    )
}

/// The shared in-memory container of two stores that must see the same data.
@MainActor
func makeContainer() throws -> ModelContainer {
    try ModelContainer(
        for: Schema(versionedSchema: FoodSafeSchemaV1.self),
        migrationPlan: FoodSafeMigrationPlan.self,
        configurations: ModelConfiguration("FoodSafeDataTests", isStoredInMemoryOnly: true, groupContainer: .none)
    )
}
