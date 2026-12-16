/// The texts of the shell that are not one surface's: the tab labels of N-01
/// and the fallback title of a pushed placeholder.
extension Copy {
    /// The three-tab shell (N-01, D-X-77).
    public enum shell {
        /// The first tab, S-02.
        public static let home = "Home"
        /// The second tab, S-04.
        public static let inventory = "Inventory"
        /// The third tab, S-05.
        public static let recipes = "Recipes"
        /// The pushed recipe surface before T-15 fills it: S-06's title is the
        /// recipe's own, which this placeholder cannot know.
        public static let recipe = "Recipe"
    }
}
