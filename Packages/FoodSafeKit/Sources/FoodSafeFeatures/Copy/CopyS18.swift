/// The texts of S-18 Data problem (`01-PRODUCT/SURFACE-SPECS.md` S-18).
extension Copy {
    /// S-18: the data store or the content did not open.
    public enum s18 {
        /// The title of the store variant.
        public static let storeTitle = "Your kitchen didn't open"
        /// The body of the store variant.
        public static let storeBody = "FoodSafe couldn't open the list of what's in your kitchen. It has not deleted anything."
        /// The title of the recipe variant.
        public static let recipeTitle = "The recipes didn't open"
        /// The body of the recipe variant.
        public static let recipeBody = "FoodSafe couldn't read its recipes. It has not changed anything in your kitchen."
        /// The primary button.
        public static let retry = "Try again"
        /// The secondary button, which pushes S-19.
        public static let report = "Report a problem"
        /// The line after a retry that failed.
        public static let still = "Still not working. You can send a report."
    }
}
