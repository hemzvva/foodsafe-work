/// The failure of a write (DATA-MODEL §6).
public enum WriteError: Error, Equatable, Sendable {
    /// A bad argument; the word names the check (name, quantity, ingredient,
    /// recipe, servings, step, seconds, minute).
    case invalid(String)
    /// I-14: the kitchen already holds 500 rows.
    case full
    /// The id names no record.
    case notFound
    /// `startSession` while a session is stored.
    case sessionExists
    /// The commit threw; the context was rolled back.
    case saveFailed
}
