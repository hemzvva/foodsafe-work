import FoodSafeCore

/// The text form of a session's swaps (DATA-MODEL §2, D-X-76).
///
/// Pairs `ingredientId=memberId` joined by `;`, sorted by ingredient id in
/// scalar order, empty when there are none. An id has neither `=` nor `;`
/// (I-01), so the text has one meaning.
enum SessionSwaps {
    /// The sorted text of a dictionary.
    static func encode(_ swaps: [String: String]) -> String {
        swaps.keys
            .sorted { SortKey(verbatim: $0) < SortKey(verbatim: $1) }
            .map { "\($0)=\(swaps[$0] ?? "")" }
            .joined(separator: ";")
    }

    /// The dictionary of a text, or nil when a pair is malformed or an
    /// ingredient repeats (I-16).
    static func decode(_ text: String) -> [String: String]? {
        guard !text.isEmpty else { return [:] }
        var result: [String: String] = [:]
        for pair in text.split(separator: ";", omittingEmptySubsequences: false) {
            let parts = pair.split(separator: "=", omittingEmptySubsequences: false)
            guard parts.count == 2, !parts[0].isEmpty, !parts[1].isEmpty else { return nil }
            let ingredientId = String(parts[0])
            guard result[ingredientId] == nil else { return nil }
            result[ingredientId] = String(parts[1])
        }
        return result
    }
}
