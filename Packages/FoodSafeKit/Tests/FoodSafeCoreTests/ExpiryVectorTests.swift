import Testing
@testable import FoodSafeCore

/// B-01, B-02 and B-03 against the vectors.
@Suite("B-01, B-02, B-03 expiry")
struct ExpiryVectorTests {
    @Test("B-01 days left", arguments: try Fixtures.vectors(of: "B-01"))
    func b01(_ vector: Vector) throws {
        let got = Expiry.daysLeft(expiry: try vector.day("expiry"), today: try vector.day("today"))
        let want = try vector.expected.int()
        #expect(got == want, "\(vector.label)")
    }

    @Test("B-02 alert thresholds", arguments: try Fixtures.vectors(of: "B-02"))
    func b02(_ vector: Vector) throws {
        let days = try vector.int("daysLeft")
        let alert = try vector.expected.required("alert").bool()
        let card = try vector.expected.required("expiringSoonCard").bool()
        let badge = vector.expected["badge"] ?? .null
        #expect(Expiry.isInAlert(daysLeft: days) == alert, "\(vector.label)")
        #expect(Expiry.isInExpiringCard(daysLeft: days) == card, "\(vector.label)")
        #expect(VectorText.text(Expiry.badge(daysLeft: days)) == badge, "\(vector.label)")
    }

    @Test("B-03 expiry texts", arguments: try Fixtures.vectors(of: "B-03"))
    func b03(_ vector: Vector) throws {
        let days = try vector.int("daysLeft")
        let estimate = try vector.bool("estimate")
        let kind = try vector.string("kind")
        let want = try vector.expected.string()
        switch kind {
        case "expLine":
            #expect(Expiry.expiryText(daysLeft: days, isEstimate: estimate) == want, "\(vector.label)")
        case "expiresIn":
            #expect(Expiry.expiresInText(daysLeft: days, isEstimate: estimate) == want, "\(vector.label)")
        default:
            Issue.record("unknown kind \(vector.label)")
        }
    }
}
