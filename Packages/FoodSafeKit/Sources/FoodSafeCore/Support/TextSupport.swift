/// Text helpers on Unicode scalars, never on characters (C-5).
///
/// Internal: the rules use them, the app does not.
enum TextSupport {
    /// The number of Unicode scalars of the text.
    static func scalarCount(_ text: String) -> Int {
        text.unicodeScalars.count
    }

    /// The text without the given scalars at both ends.
    static func trimmed(_ text: String, scalars: [Unicode.Scalar]) -> String {
        let set = Set(scalars)
        let all = Array(text.unicodeScalars)
        var start = 0
        var end = all.count
        while start < end, set.contains(all[start]) { start += 1 }
        while end > start, set.contains(all[end - 1]) { end -= 1 }
        return String(String.UnicodeScalarView(all[start..<end]))
    }

    /// The first `scalars` scalars of the text.
    static func cut(_ text: String, scalars: Int) -> String {
        let all = Array(text.unicodeScalars)
        guard all.count > scalars, scalars >= 0 else { return text }
        return String(String.UnicodeScalarView(all[0..<scalars]))
    }
}
