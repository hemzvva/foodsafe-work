import Testing
@testable import FoodSafeCore

/// B-18 against the vectors.
@Suite("B-18 outcomes")
struct OutcomesVectorTests {
    @Test("B-18 tally", arguments: try Fixtures.vectors(of: "B-18"))
    func b18(_ vector: Vector) throws {
        let events = try vector.array("events").map { event in
            TallyEvent(
                outcome: try event.required("outcome").outcome(),
                daysLeftAtEvent: try event.required("daysLeftAtEvent").int(),
                day: try event.required("at").dayOfInstant()
            )
        }
        let today = try vector.value("now").dayOfInstant()
        let tally = Outcomes.tally(events, today: today)
        let usedInTime = try vector.expected.required("usedInTime").int()
        let thrownAway = try vector.expected.required("thrownAway").int()
        #expect(tally.usedInTime == usedInTime, "\(vector.label)")
        #expect(tally.thrownAway == thrownAway, "\(vector.label)")
    }
}
