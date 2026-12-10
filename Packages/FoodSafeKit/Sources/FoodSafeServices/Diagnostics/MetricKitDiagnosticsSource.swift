import Foundation
import MetricKit

/// The MetricKit subscriber: the only file in the app that imports MetricKit
/// (FIELD-QUALITY §5, ARCHITECTURE §1).
///
/// It saves nothing and decides nothing: each payload becomes a
/// `DiagnosticArrival` and goes to the closure that the app gives, which hands
/// it to `DiagnosticsStore`. The counts are the four kinds the app keeps;
/// daily metric payloads are ignored.
public final class MetricKitDiagnosticsSource: NSObject, MXMetricManagerSubscriber, DiagnosticsSource {
    private let onArrival: @Sendable (DiagnosticArrival) -> Void

    public init(onArrival: @escaping @Sendable (DiagnosticArrival) -> Void) {
        self.onArrival = onArrival
    }

    public func start() {
        MXMetricManager.shared.add(self)
    }

    public func didReceive(_ payloads: [MXDiagnosticPayload]) {
        for payload in payloads {
            onArrival(DiagnosticArrival(
                json: payload.jsonRepresentation(),
                crash: payload.crashDiagnostics?.count ?? 0,
                hang: payload.hangDiagnostics?.count ?? 0,
                cpu: payload.cpuExceptionDiagnostics?.count ?? 0,
                disk: payload.diskWriteExceptionDiagnostics?.count ?? 0
            ))
        }
    }
}
