/// The texts of S-02 Home (`01-PRODUCT/SURFACE-SPECS.md` S-02).
extension Copy {
    /// S-02: the Home tab.
    public enum s02 {
        /// The page title.
        public static let title = "My Kitchen"
        /// The heart in the header (D-02-2).
        public static let savedLabel = "Saved recipes"
        /// The gear in the header (D-X-78).
        public static let settingsLabel = "Settings"
        /// The floating plus (D-X-79).
        public static let addLabel = "Add ingredient"
        /// The heading above the cards.
        public static let overview = "Quick Overview"
        /// The card of rows that expire tomorrow or sooner.
        public static let cardExpiring = "Expiring Soon"
        /// The card of rows in the state Low Stock.
        public static let cardLow = "Low Stock"
        /// The card of rows in the state Almost Empty.
        public static let cardAlmost = "Almost Empty"
        /// E-05: the status card when no row needs attention.
        public static let calm = "Nothing needs attention"
        /// The label of the cook-next card.
        public static let cookNext = "Cook next"
        /// The label of the card of the cooking session.
        public static let cookingNow = "Cooking now"
        /// The spoken hint of the banner, which opens S-12.
        public static let bannerHint = "Shows what to use first."
        /// The spoken hint of a card, which opens Inventory with its filter.
        public static let cardHint = "Shows these items in Inventory."
        /// E-01: the title of the empty kitchen.
        public static let emptyTitle = "Your kitchen is empty"
        /// E-01: the sentence under it.
        public static let emptyMessage = "Add what you have. FoodSafe then shows what to use first and what you can cook."
        /// E-01: the button that opens the add picker.
        public static let emptyAction = "Add an ingredient"
    }
}
