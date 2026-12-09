/// The badge of an inventory row (B-03). The raw value is the word shown.
public enum Badge: String, Sendable, CaseIterable, Equatable {
    case expired = "Expired"
    case soon = "Soon"
}
