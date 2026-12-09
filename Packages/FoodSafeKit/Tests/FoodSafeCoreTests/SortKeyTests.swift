import Testing
@testable import FoodSafeCore

/// Scalar order, lower casing and the prefix rule of C-7.
@Suite("SortKey")
struct SortKeyTests {
    @Test("SortKey a prefix sorts first")
    func prefix() {
        #expect(SortKey(verbatim: "app") < SortKey(verbatim: "apple"))
    }

    @Test("SortKey names compare in lower case by scalar value")
    func lowercasing() {
        #expect(SortKey(lowercasing: "Apple") == SortKey(lowercasing: "apple"))
        #expect(SortKey(lowercasing: "apple") < SortKey(lowercasing: "Banana"))
        // A capital sorts before a lower-case letter when the case is kept.
        #expect(SortKey(verbatim: "B") < SortKey(verbatim: "a"))
    }

    @Test("SortKey equal texts have equal keys")
    func equality() {
        #expect(SortKey(verbatim: "id-1") == SortKey(verbatim: "id-1"))
        #expect(SortKey(verbatim: "id-1") != SortKey(verbatim: "id-2"))
    }
}
