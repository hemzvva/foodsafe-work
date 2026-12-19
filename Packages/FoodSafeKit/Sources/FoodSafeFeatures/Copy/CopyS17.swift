/// The texts of S-17 This month, the tally card of S-02
/// (`01-PRODUCT/SURFACE-SPECS.md` S-17, D-X-86).
extension Copy {
    /// S-17: the month's tally.
    public enum s17 {
        /// The card's title.
        public static let title = "This month"
        /// The label of the first number (B-18).
        public static let usedLabel = "Used in time"
        /// The label of the second number (B-18).
        public static let thrownLabel = "Thrown away"
        /// The kind line, only when nothing was thrown away.
        public static let note = "Nothing thrown away so far. Nice."
    }
}
