/// A total order on text by Unicode scalar value (C-7).
///
/// Every order of the rules ends with a text key built from this type, so
/// equal names sort the same way on every device, and a prefix sorts first.
public struct SortKey: Sendable, Hashable, Comparable {
    private let scalars: [Unicode.Scalar]

    /// The scalars of the lower-cased text, for names and titles.
    public init(lowercasing text: String) {
        scalars = Array(text.lowercased().unicodeScalars)
    }

    /// The scalars of the text as written, for ids.
    public init(verbatim text: String) {
        scalars = Array(text.unicodeScalars)
    }

    public static func < (lhs: SortKey, rhs: SortKey) -> Bool {
        let shared = min(lhs.scalars.count, rhs.scalars.count)
        for index in 0..<shared where lhs.scalars[index] != rhs.scalars[index] {
            return lhs.scalars[index].value < rhs.scalars[index].value
        }
        return lhs.scalars.count < rhs.scalars.count
    }
}
