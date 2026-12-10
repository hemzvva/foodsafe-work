/// The screen-awake seam (ARCHITECTURE §4, S-07): keeps the screen on during
/// cooking, and gives the system's setting back on every exit (D-X-89,
/// R-07-10).
public protocol ScreenAwake: Sendable {
    /// Keeps the screen on; called while the cooking screen is visible.
    @MainActor func keepOn()

    /// Puts the system's setting back; called on every exit.
    @MainActor func restore()
}
