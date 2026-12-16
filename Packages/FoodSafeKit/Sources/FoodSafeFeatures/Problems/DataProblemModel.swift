import FoodSafeCore
import Observation

/// The state and actions of S-18 Data problem (SURFACE-SPECS S-18, D-18-1).
///
/// Two variants, one per thing that did not open; two controls, `Try again`
/// and `Report a problem`; and the `still` line after a retry that failed
/// (R-18-3). A retry re-runs the launch steps and reports whether they
/// succeeded, so the screen stays while they fail.
@MainActor
@Observable
public final class DataProblemModel {
    /// The controls of the screen, in order (A-18-1).
    public enum Action: String, Sendable, CaseIterable, Equatable {
        case retry
        case report
    }

    public let variant: DataProblemVariant
    /// True while the retry runs: the button shows a spinner and is off.
    public private(set) var isRetrying = false
    /// True after a retry that failed: the `still` line shows (R-18-3).
    public private(set) var retryFailed = false
    /// The report opened from this screen: the launch failure needs no facts of
    /// its own, so Items and Reminder read `unknown` (R-18-4, FIELD-QUALITY §3.1).
    public private(set) var reportSeed: ReportRecord?

    private let retry: @MainActor () async -> Bool
    private let onReport: @MainActor (ReportRecord) -> Void
    private let eventLines: [String]

    /// - Parameters:
    ///   - retry: opens again with the launch steps; true when it succeeded.
    ///   - onReport: shows the report, S-19.
    ///   - eventLines: the log lines at the failure, which the report holds.
    public init(
        variant: DataProblemVariant,
        eventLines: [String] = [],
        retry: @escaping @MainActor () async -> Bool,
        onReport: @escaping @MainActor (ReportRecord) -> Void = { _ in }
    ) {
        self.variant = variant
        self.eventLines = eventLines
        self.retry = retry
        self.onReport = onReport
    }

    /// The screen's title, by variant.
    public var title: String {
        variant == .store ? Copy.s18.storeTitle : Copy.s18.recipeTitle
    }

    /// The screen's explanation, by variant.
    public var body: String {
        variant == .store ? Copy.s18.storeBody : Copy.s18.recipeBody
    }

    /// The picture of the art set: a calm kitchen scene, then the empty recipe book.
    public var art: ArtSubject {
        variant == .store ? .spot("empty-kitchen") : .spot("no-recipes")
    }

    /// Exactly the two controls of the screen (A-18-1).
    public var actions: [Action] { Action.allCases }

    /// Opens again; on success the launch router leaves this screen, on
    /// failure it stays and shows `still`.
    public func tryAgain() async {
        guard !isRetrying else { return }
        isRetrying = true
        retryFailed = false
        let opened = await retry()
        isRetrying = false
        retryFailed = !opened
    }

    /// Builds the report of the failure and shows it (R-18-4).
    public func reportProblem() {
        var record = ReportRecord()
        record.items = nil
        record.reminderMinute = -1
        record.eventLines = eventLines
        reportSeed = record
        onReport(record)
    }
}
