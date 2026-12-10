import Foundation

/// One diagnostic payload on its way to the store (FIELD-QUALITY §5): the
/// JSON that MetricKit made, and the four counts of its diagnostics.
public struct DiagnosticArrival: Sendable, Equatable {
    public let json: Data
    public let crash: Int
    public let hang: Int
    public let cpu: Int
    public let disk: Int

    public init(json: Data, crash: Int, hang: Int, cpu: Int, disk: Int) {
        self.json = json
        self.crash = crash
        self.hang = hang
        self.cpu = cpu
        self.disk = disk
    }

    /// Whether at least one count is above zero: an arrival without one is
    /// dropped without a file and without an event.
    public var hasContent: Bool {
        crash > 0 || hang > 0 || cpu > 0 || disk > 0
    }
}

/// Delivers each diagnostic payload that the system produces
/// (FIELD-QUALITY §5). The real type is `MetricKitDiagnosticsSource`.
public protocol DiagnosticsSource: Sendable {
    /// Registers with the system; called once at launch.
    func start()
}
