import FoodSafeCore

/// The texts of S-14 Starter picker (`01-PRODUCT/SURFACE-SPECS.md` S-14).
extension Copy {
    /// S-14: mark what the kitchen already has.
    public enum s14 {
        /// The page title (D-14-1).
        public static let title = "What's in your kitchen?"
        /// The line under the title (D-14-1).
        public static let subtitle = "Tap what you already have. Amounts and dates are typical guesses; you can change any of them later."
        /// The label of the daily reminder switch (D-14-2).
        public static let reminder = "Daily reminder"
        /// The line under the reminder switch; the time is the system's time text.
        public static func reminderLine(_ time: String) -> String {
            "Each evening at \(time): what to use first."
        }
        /// The primary button while nothing is selected (D-14-1).
        public static let addToKitchen = "Add to my kitchen"
        /// The primary button for one pick (R-00-1).
        public static let addOne = "Add 1 item"
        /// The primary button for one or more picks (R-00-1).
        public static func addMany(_ count: Int) -> String {
            count == 1 ? addOne : "Add \(count) items"
        }
        /// The button that leaves without adding a row.
        public static let skip = "Skip"

        /// The plural name of a category, as the sections and the mockup's
        /// tiles write it (R-00-9).
        public static func category(_ category: IngredientCategory) -> String {
            switch category {
            case .vegetables: "Vegetables"
            case .fruits: "Fruits"
            case .dairy: "Dairy"
            case .grains: "Grains"
            case .proteins: "Proteins"
            case .others: "Others"
            }
        }
    }
}
