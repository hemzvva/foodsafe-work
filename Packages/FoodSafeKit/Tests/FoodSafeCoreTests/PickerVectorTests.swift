import Testing
@testable import FoodSafeCore

/// B-27 against the vectors.
@Suite("B-27 add picker")
struct PickerVectorTests {
    @Test("B-27 add picker and owned text", arguments: try Fixtures.vectors(of: "B-27"))
    func b27(_ vector: Vector) throws {
        let content = try Fixtures.content(of: vector)
        switch try vector.string("kind") {
        case "search":
            let got = AddPicker.search(try vector.string("query"), in: content)
            let want = try vector.expectedTexts()
            #expect(got == want, "\(vector.label)")
        case "category":
            let category = try vector.value("category").category()
            let got = AddPicker.category(category, in: content)
            let want = try vector.expectedTexts()
            #expect(got == want, "\(vector.label)")
        case "custom":
            let got = AddPicker.customName(for: try vector.string("query"), in: content)
            let want: String? = vector.expected.isNull ? nil : try vector.expected.string()
            #expect(got == want, "\(vector.label)")
        case "about":
            let got = AddPicker.aboutText(shelfDays: try vector.int("shelfDays"))
            let text = try vector.expected.string()
            #expect(got == text, "\(vector.label)")
        case "owned":
            let rows = try Fixtures.rows(try vector.array("rows"), content: content)
            let got = AddPicker.youHave(rows: rows, ingredientId: try vector.string("ingredientId"))
            let want: String? = vector.expected.isNull ? nil : try vector.expected.string()
            #expect(got == want, "\(vector.label)")
        default:
            Issue.record("unknown kind \(vector.label)")
        }
    }
}
