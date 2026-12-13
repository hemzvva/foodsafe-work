import FoodSafeCore
import Foundation

#if canImport(AlarmKit)
import AlarmKit

/// The metadata of a timer's alarm. AlarmKit wants a metadata type and allows
/// an empty implementation (COOKING-TIMERS-AND-ALARMS §3).
struct TimerAlarmInfo: AlarmMetadata {}

/// The AlarmKit implementation of the alarm seam (COOKING-TIMERS-AND-ALARMS
/// §4).
///
/// Every name and shape below is the one that §3 records from Apple's pages
/// and the WWDC transcript; AlarmKit does not exist in a local build, so the
/// first CI build settles the exact parameter set (§8). The alarm is
/// alert-only: no countdown, no Live Activity and no widget extension.
public struct AlarmKitService: AlarmService {
    public init() {}

    public func authorization() async -> PermissionState {
        Self.word(AlarmManager.shared.authorizationState)
    }

    public func requestAuthorization() async throws -> PermissionState {
        Self.word(try await AlarmManager.shared.requestAuthorization())
    }

    public func entries() async -> [SystemAlarmEntry] {
        // `alarms` throws; a read that fails is treated as an empty system list.
        // The plan is rebuilt on every trigger, so the next good read repairs it
        // (DOUBT-LOG D-121: no event code exists for a failed alarm read).
        let alarms = (try? AlarmManager.shared.alarms) ?? []
        return alarms.map { alarm in
            var fireDate: Double?
            if case let .fixed(date) = alarm.schedule {
                fireDate = date.timeIntervalSince1970
            }
            let isAlerting: Bool
            switch alarm.state {
            case .alerting: isAlerting = true
            default: isAlerting = false
            }
            return SystemAlarmEntry(
                id: alarm.id.uuidString.lowercased(),
                fireDate: fireDate,
                isAlerting: isAlerting
            )
        }
    }

    public func schedule(title: String, fireDate: Double) async throws -> String {
        let alert = AlarmPresentation.Alert(
            title: LocalizedStringResource("\(title)"),
            secondaryButton: nil,
            secondaryButtonBehavior: nil
        )
        // The tint is left to the system: a tint is a SwiftUI Color, and this
        // layer does not import SwiftUI (task card T-02, "Do not").
        let attributes = AlarmAttributes(
            presentation: AlarmPresentation(alert: alert),
            metadata: TimerAlarmInfo()
        )
        // The stop control is the system's, and the sound is the system's own
        // (COOKING-TIMERS §4), so only the schedule and the attributes are given.
        let configuration = AlarmManager.AlarmConfiguration.alarm(
            schedule: .fixed(Date(timeIntervalSince1970: fireDate)),
            attributes: attributes
        )
        let alarm = try await AlarmManager.shared.schedule(id: UUID(), configuration: configuration)
        return alarm.id.uuidString.lowercased()
    }

    public func cancel(id: String) async throws {
        let value = try uuid(of: id)
        try AlarmManager.shared.cancel(id: value)
    }

    public func stop(id: String) async throws {
        let value = try uuid(of: id)
        try AlarmManager.shared.stop(id: value)
    }

    public func updates() async -> AsyncStream<AlarmUpdate> {
        let (stream, continuation) = AsyncStream.makeStream(of: AlarmUpdate.self)
        let alarmListener = Task {
            for await _ in AlarmManager.shared.alarmUpdates {
                continuation.yield(.alarms)
            }
        }
        let authorizationListener = Task {
            for await _ in AlarmManager.shared.authorizationUpdates {
                continuation.yield(.authorization)
            }
        }
        continuation.onTermination = { _ in
            alarmListener.cancel()
            authorizationListener.cancel()
        }
        return stream
    }

    private static func word(_ state: AlarmManager.AuthorizationState) -> PermissionState {
        switch state {
        case .authorized: .authorized
        case .denied: .denied
        case .notDetermined: .notDetermined
        default: .denied
        }
    }

    private func uuid(of id: String) throws -> UUID {
        guard let value = UUID(uuidString: id) else { throw AlarmServiceError.invalidId(id) }
        return value
    }
}
#endif
