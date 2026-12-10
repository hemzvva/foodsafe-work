/// Cleaning of a stored text (DATA-MODEL §5).
///
/// One place decides what a note or a name is before it is written. Core's
/// `TextSupport` is internal to Core and is not used here.
public enum FieldText {
    /// Replaces each control scalar with a space, trims spaces at both ends,
    /// keeps whole characters while their scalars stay within `max`, trims
    /// spaces again, and returns the result. Idempotent, and an emoji is never
    /// cut in two.
    public static func clean(_ text: String, max: Int) -> String {
        let replaced = String(String.UnicodeScalarView(
            text.unicodeScalars.map { isControl($0) ? Unicode.Scalar(0x20) : $0 }
        ))
        return trimmedSpaces(keptWholeCharacters(trimmedSpaces(replaced), max: max))
    }

    /// True when the text holds a control scalar, which a stored name or note
    /// may not (I-11).
    static func hasControl(_ text: String) -> Bool {
        text.unicodeScalars.contains(where: isControl)
    }

    /// The number of Unicode scalars of the text (C-5: never characters).
    static func scalarCount(_ text: String) -> Int {
        text.unicodeScalars.count
    }

    private static func isControl(_ scalar: Unicode.Scalar) -> Bool {
        (0x00...0x1F).contains(scalar.value) || (0x7F...0x9F).contains(scalar.value)
    }

    private static func trimmedSpaces(_ text: String) -> String {
        let scalars = Array(text.unicodeScalars)
        var start = 0
        var end = scalars.count
        while start < end, scalars[start].value == 0x20 { start += 1 }
        while end > start, scalars[end - 1].value == 0x20 { end -= 1 }
        return String(String.UnicodeScalarView(scalars[start..<end]))
    }

    private static func keptWholeCharacters(_ text: String, max: Int) -> String {
        guard max >= 0 else { return "" }
        var result = ""
        var count = 0
        for character in text {
            let scalars = character.unicodeScalars.count
            guard count + scalars <= max else { break }
            count += scalars
            result.append(character)
        }
        return result
    }
}
