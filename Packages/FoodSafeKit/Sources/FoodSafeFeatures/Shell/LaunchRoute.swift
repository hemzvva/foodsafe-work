import FoodSafeCore

/// The variant of S-18: which thing did not open (S-18, R-18-1).
public enum DataProblemVariant: String, Sendable, Equatable, CaseIterable {
    /// The data store could not be built or read (`store.open.fail`).
    case store
    /// The bundled recipes failed to load or validate (`content.load.fail`).
    case recipe
}

/// The first surface of a launch (N-08).
public enum LaunchRoute: Equatable, Sendable {
    case dataProblem(DataProblemVariant)
    case welcome
    case starter
    case tabs

    /// N-08: exactly one surface. S-18 wins over everything; when both the
    /// store and the content failed, the store variant shows (R-18-1). Then
    /// S-01 while the welcome was not passed, S-14 while the starter list was
    /// not answered, the tabs otherwise.
    public static func decide(
        contentFailed: Bool = false,
        storeFailed: Bool = false,
        welcomeDone: Bool,
        starterDone: Bool
    ) -> LaunchRoute {
        if storeFailed { return .dataProblem(.store) }
        if contentFailed { return .dataProblem(.recipe) }
        if !welcomeDone { return .welcome }
        if !starterDone { return .starter }
        return .tabs
    }
}
