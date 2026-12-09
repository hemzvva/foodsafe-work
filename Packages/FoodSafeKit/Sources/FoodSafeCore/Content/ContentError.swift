/// The one error type of Core (C-11), thrown only by the content decoding.
///
/// Each case carries one text that names where the problem is; `code` is the
/// case name, which is what the event log writes (B-26). The place is for a
/// developer's test message and is never logged.
public enum ContentError: Error, Equatable, Sendable {
    /// Text that is not JSON, a wrong shape, a missing or mistyped field, a
    /// decimal that `parseDecimal` refuses, or a unit, zone or category
    /// outside its list.
    case unreadable(String)
    case badId(String)
    case badIngredient(String)
    case badLine(String)
    case badRecipe(String)
    case badStep(String)
    case badArtId(String)
    case badCluster(String)
    case badFactor(String)
    case missingFactor(String)
    case badTimer(String)

    /// The case name, as a literal.
    public var code: String {
        switch self {
        case .unreadable: "unreadable"
        case .badId: "badId"
        case .badIngredient: "badIngredient"
        case .badLine: "badLine"
        case .badRecipe: "badRecipe"
        case .badStep: "badStep"
        case .badArtId: "badArtId"
        case .badCluster: "badCluster"
        case .badFactor: "badFactor"
        case .missingFactor: "missingFactor"
        case .badTimer: "badTimer"
        }
    }
}
