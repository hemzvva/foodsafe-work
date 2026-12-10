import FoodSafeCore
@testable import FoodSafeData
import Foundation
import SwiftData
import Testing

@MainActor
@Suite("Data: the tally")
struct TallyTests {
    /// A stored outcome at a day number.
    func outcome(_ id: Int, dayNumber: Int, outcome: Outcome = .used) -> StoredOutcome {
        StoredOutcome(
            id: testUUID(id),
            outcomeRaw: outcome.rawValue,
            sourceRaw: OutcomeSource.manual.rawValue,
            ingredientId: "tomato",
            name: "Tomato",
            quantityHundredths: 100,
            unitRaw: MeasureUnit.g.rawValue,
            zoneRaw: StorageZone.pantry.rawValue,
            daysLeftAtEvent: 0,
            instant: 0,
            dayNumber: dayNumber
        )
    }

    func day(_ iso: String) throws -> CalendarDay {
        try #require(CalendarDay(iso: iso))
    }

    @Test("B-18 only the month asked comes back, at every boundary")
    func monthBoundaries() throws {
        let store = try makeStore()
        let days = [
            "2025-12-31", "2026-01-01", "2026-01-15", "2026-01-31",
            "2026-02-01", "2026-02-28", "2026-12-31", "2027-01-01",
        ]
        for (index, iso) in days.enumerated() {
            let value = try day(iso)
            store.testContext.insert(outcome(index + 1, dayNumber: value.dayNumber))
        }
        try store.testContext.save()

        let january = try store.outcomes(inMonthOf: try day("2026-01-20"))
        #expect(january.count == 3)
        let february = try store.outcomes(inMonthOf: try day("2026-02-10"))
        #expect(february.count == 2)
        let december = try store.outcomes(inMonthOf: try day("2026-12-01"))
        #expect(december.count == 1)
        let decemberLast = try day("2026-12-31")
        #expect(december.first?.day == decemberLast)
    }

    @Test("B-18 the fetch descriptor is the month's day range")
    func descriptor() throws {
        let store = try makeStore()
        let day = try day("2026-02-10")
        let range = KitchenStore.monthDayRange(of: day)
        let februaryFirst = try self.day("2026-02-01")
        let februaryLast = try self.day("2026-02-28")
        #expect(range.lowerBound == februaryFirst.dayNumber)
        #expect(range.upperBound == februaryLast.dayNumber)

        store.testContext.insert(outcome(1, dayNumber: range.lowerBound))
        store.testContext.insert(outcome(2, dayNumber: range.upperBound))
        store.testContext.insert(outcome(3, dayNumber: range.lowerBound - 1))
        store.testContext.insert(outcome(4, dayNumber: range.upperBound + 1))
        try store.testContext.save()

        let fetched = try store.testContext.fetch(store.outcomeDescriptor(forMonthOf: day))
        #expect(fetched.count == 2)
    }

    @Test("B-18 the first and last month of the year, and the representable ends")
    func monthRangeEdges() throws {
        let midJanuary = try day("2026-01-15")
        let januaryFirst = try day("2026-01-01")
        let januaryLast = try day("2026-01-31")
        #expect(KitchenStore.monthDayRange(of: midJanuary).lowerBound == januaryFirst.dayNumber)
        #expect(KitchenStore.monthDayRange(of: midJanuary).upperBound == januaryLast.dayNumber)
        let midDecember = try day("2026-12-15")
        let decemberLast = try day("2026-12-31")
        #expect(KitchenStore.monthDayRange(of: midDecember).upperBound == decemberLast.dayNumber)
        #expect(KitchenStore.monthDayRange(of: CalendarDay.first).lowerBound == CalendarDay.first.dayNumber)
        #expect(KitchenStore.monthDayRange(of: CalendarDay.last).upperBound == CalendarDay.last.dayNumber)
    }

    @Test("I-15 two outcomes with one id in the month are both left out")
    func duplicateOutcome() throws {
        let sink = RecordingSink()
        let store = try makeStore(sink: sink)
        let value = try day("2026-03-10")
        store.testContext.insert(outcome(1, dayNumber: value.dayNumber))
        store.testContext.insert(outcome(1, dayNumber: value.dayNumber))
        try store.testContext.save()

        let events = try store.outcomes(inMonthOf: value)
        #expect(events.isEmpty)
        #expect(sink.details == ["event"])
        let storedCount = try store.testContext.fetchCount(FetchDescriptor<StoredOutcome>())
        #expect(storedCount == 2)
    }

    @Test("I-15 an outcome that fails I-15 is left out and kept, and event is reported once")
    func invalidOutcome() throws {
        let sink = RecordingSink()
        let store = try makeStore(sink: sink)
        let value = try day("2026-03-10")
        let bad = outcome(1, dayNumber: value.dayNumber)
        bad.quantityHundredths = 0
        let good = outcome(2, dayNumber: value.dayNumber)
        store.testContext.insert(bad)
        store.testContext.insert(good)
        try store.testContext.save()

        let events = try store.outcomes(inMonthOf: value)
        #expect(events.count == 1)
        #expect(sink.count(of: .stateInvalid) == 1)
        #expect(sink.details == ["event"])
        let storedCount = try store.testContext.fetchCount(FetchDescriptor<StoredOutcome>())
        #expect(storedCount == 2)

        _ = try store.outcomes(inMonthOf: value)
        #expect(sink.count(of: .stateInvalid) == 1)
    }
}
