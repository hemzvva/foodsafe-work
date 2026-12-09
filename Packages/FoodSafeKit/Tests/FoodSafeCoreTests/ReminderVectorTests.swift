import Testing
@testable import FoodSafeCore

/// B-17 against the vectors.
@Suite("B-17 daily reminder")
struct ReminderVectorTests {
    @Test("B-17 daily reminder", arguments: try Fixtures.vectors(of: "B-17"))
    func b17(_ vector: Vector) throws {
        let content = try Fixtures.content()
        switch try vector.string("kind") {
        case "kitchen", "rows":
            let rows: [Row]
            if let kitchen = try vector.optionalText("kitchen") {
                rows = try Fixtures.kitchen(kitchen, content: content)
            } else {
                rows = try Fixtures.rows(try vector.array("rows"), content: content)
            }
            let requests = DailyReminder.requests(
                rows: rows,
                today: try vector.day("today"),
                nowMinute: try vector.int("nowMinuteOfDay"),
                reminderMinute: try vector.int("reminderMinuteOfDay")
            )
            let got = JSONValue.array(requests.map { request in
                .object([
                    "identifier": .string(request.identifier),
                    "title": .string(request.title),
                    "body": .string(request.body),
                ])
            })
            #expect(got == vector.expected, "\(vector.label)")
        case "defaults":
            let want = try vector.expected.required("reminderMinuteOfDay").int()
            #expect(Policy.defaultReminderMinute == want, "\(vector.label)")
        default:
            Issue.record("unknown kind \(vector.label)")
        }
    }
}
