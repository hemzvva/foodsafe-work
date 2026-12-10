/// Every fixed text of the app, in one place (`03-ENGINEERING/ARCHITECTURE.md` §6).
/// A text that a rule writes (an amount, a badge, a status) is not here: it
/// comes from Core. The strings shared by every surface are in §2 of
/// `01-PRODUCT/SURFACE-SPECS.md`.
public enum Copy {
    /// The Undo button of the Undo bar (R-00-5).
    public static let undo = "Undo"
    /// The toast after a cook updated the kitchen (R-00-6).
    public static let kitchenUpdated = "Kitchen updated"
    /// The toast after a report was copied (R-00-6).
    public static let copied = "Copied"
}
