import FoodSafeData
import Testing

@Suite("Data: text cleaning")
struct FieldTextTests {
    @Test("I-11 control scalars become spaces and the ends are trimmed")
    func controls() {
        #expect(FieldText.clean(" a\tb\nc\u{7F}d ", max: 100) == "a b c d")
    }

    @Test("I-11 clean is idempotent")
    func idempotent() {
        let samples = ["  a  b  ", "🍅🍅", "a\u{0}b", "", "   ", "é👨‍👩‍👧‍👦"]
        for sample in samples {
            let once = FieldText.clean(sample, max: 5)
            #expect(FieldText.clean(once, max: 5) == once)
        }
    }

    @Test("I-11 clean keeps whole characters and never cuts an emoji")
    func wholeCharacters() {
        let family = "👨‍👩‍👧‍👦"
        #expect(family.unicodeScalars.count > 1)
        #expect(FieldText.clean("a" + family, max: 2) == "a")
        #expect(FieldText.clean("a" + family, max: 1 + family.unicodeScalars.count) == "a" + family)
        #expect(FieldText.clean("🍅", max: 1) == "🍅")
    }

    @Test("I-11 a cut can leave a trailing space, and it is trimmed")
    func trailingSpace() {
        #expect(FieldText.clean("abc ", max: 3) == "abc")
        #expect(FieldText.clean("ab c", max: 3) == "ab")
    }
}
