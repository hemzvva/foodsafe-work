/// The texts of S-12 Use First (`01-PRODUCT/SURFACE-SPECS.md` S-12).
extension Copy {
    /// S-12: the list of what to use first.
    public enum s12 {
        /// The page title.
        public static let title = "Expiration Priority"
        /// The label of the circle that marks a row as used up (D-12-3).
        public static func checkLabel(_ name: String) -> String {
            "Mark \(name) as used up"
        }
        /// The title of the tips card.
        public static let tipsTitle = "Tips"
        /// The text of the tips card.
        public static let tipsCopy = "Use these ingredients first to reduce food waste!"
        /// The button of the tips card (D-12-2).
        public static let findRecipes = "Find recipes"
        /// E-05a: the list is empty.
        public static let allClearTitle = "All clear"
        /// E-05a: the sentence under it.
        public static let allClearMessage = "Nothing is close to its date."
    }
}
