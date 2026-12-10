import FoodSafeCore
import Foundation
import SwiftData


/// The tally read of DATA-MODEL §6 and §8.
extension KitchenStore {
    /// The outcomes of the month of `day`, found by a predicate on the day
    /// range so that older history is never loaded. An outcome that fails
    /// I-15 is left out and kept.
    public func outcomes(inMonthOf day: CalendarDay) throws -> [TallyEvent] {
        let outcomes = try fetch(outcomeDescriptor(forMonthOf: day))
        var perId: [String: Int] = [:]
        for outcome in outcomes { perId[outcome.id, default: 0] += 1 }
        var result: [TallyEvent] = []
        var hasInvalid = false
        for outcome in outcomes {
            // I-15's uniqueness is checked within the month read. A duplicate in
            // another month could be seen without loading the models by a
            // fetchCount with an id predicate; Undo (`restore`) deletes every
            // outcome with the id, so it would remove the other month's outcome
            // too.
            guard StoredChecks.outcomeIsValid(outcome), perId[outcome.id, default: 0] == 1,
                  let value = Outcome(rawValue: outcome.outcomeRaw)
            else {
                hasInvalid = true
                continue
            }
            result.append(TallyEvent(
                outcome: value,
                daysLeftAtEvent: outcome.daysLeftAtEvent,
                day: CalendarDay(dayNumber: outcome.dayNumber)
            ))
        }
        if hasInvalid { reportOnce(.event) }
        return result
    }

    /// The descriptor of the month read: no predicate but the day range. The
    /// test compares it to the month's first and last day (DATA-MODEL §10
    /// test 7).
    func outcomeDescriptor(forMonthOf day: CalendarDay) -> FetchDescriptor<StoredOutcome> {
        let range = Self.monthDayRange(of: day)
        let first = range.lowerBound
        let last = range.upperBound
        return FetchDescriptor(
            predicate: #Predicate { $0.dayNumber >= first && $0.dayNumber <= last }
        )
    }

    /// The day numbers from the first to the last day of the month of `day`.
    static func monthDayRange(of day: CalendarDay) -> ClosedRange<Int> {
        let first = day.dayNumber - (day.day - 1)
        if day.year == 9999 && day.month == 12 {
            return first...CalendarDay.last.dayNumber
        }
        let probe = CalendarDay(dayNumber: first).adding(days: 32)
        let nextFirst = probe.dayNumber - (probe.day - 1)
        return first...(nextFirst - 1)
    }
}
