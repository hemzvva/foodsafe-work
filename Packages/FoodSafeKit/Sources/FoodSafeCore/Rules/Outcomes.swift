/// One outcome as the tally reads it: what happened, the days left at the event,
/// and the day of the event in the person's calendar.
public struct TallyEvent: Sendable, Equatable {
    public let outcome: Outcome
    public let daysLeftAtEvent: Int
    public let day: CalendarDay

    public init(outcome: Outcome, daysLeftAtEvent: Int, day: CalendarDay) {
        self.outcome = outcome
        self.daysLeftAtEvent = daysLeftAtEvent
        self.day = day
    }
}

/// The This-month card's two numbers.
public struct MonthTally: Sendable, Equatable {
    public let usedInTime: Int
    public let thrownAway: Int

    public init(usedInTime: Int, thrownAway: Int) {
        self.usedInTime = usedInTime
        self.thrownAway = thrownAway
    }
}

/// B-18: the monthly tally of the outcomes.
public enum Outcomes {
    /// Counts the events of the calendar month of `today`: used in time are the
    /// `used` events with 0 or more days left, thrown away every `thrownAway` event.
    public static func tally(_ events: [TallyEvent], today: CalendarDay) -> MonthTally {
        let month = events.filter { $0.day.year == today.year && $0.day.month == today.month }
        return MonthTally(
            usedInTime: month.filter { $0.outcome == .used && $0.daysLeftAtEvent >= 0 }.count,
            thrownAway: month.filter { $0.outcome == .thrownAway }.count
        )
    }
}
