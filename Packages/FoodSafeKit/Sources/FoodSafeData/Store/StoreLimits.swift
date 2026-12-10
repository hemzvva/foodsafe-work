/// The numbers of the stored data (DATA-MODEL §5).
///
/// A test lists the same numbers as literals and compares them, so a change in
/// one place alone fails.
public enum StoreLimits {
    /// I-14: the most rows the kitchen holds (D-X-75).
    public static let maxRows = 500
    /// I-11, I-15: the most scalars of a name.
    public static let maxNameScalars = 60
    /// I-11: the most scalars of a note.
    public static let maxNoteScalars = 200
    /// I-12, I-15: the largest quantity in hundredths (99,999.99).
    public static let maxQuantityHundredths = 9_999_999
    /// I-16: the most servings of a session.
    public static let maxServings = 12
    /// I-17: how far `endsAt` may be from `startedAt + duration`.
    public static let timerSumTolerance = 0.001
}
