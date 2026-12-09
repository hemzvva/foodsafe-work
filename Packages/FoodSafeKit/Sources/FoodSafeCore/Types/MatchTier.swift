/// The tier of a recipe against the kitchen (B-08); a recipe in no tier has nil.
public enum MatchTier: String, Sendable, CaseIterable, Equatable {
    case readyNow, almostReady, smartSwap
}
