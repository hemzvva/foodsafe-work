/// How a recipe line is shown to the person (B-08).
public enum ShownState: String, Sendable, CaseIterable, Equatable {
    case have, swap, missing, missingOptional
}
