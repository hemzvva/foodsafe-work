import FoodSafeCore
import Foundation

#if canImport(AlarmKit)
import AlarmKit
import SwiftUI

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
    /// The alert's tint: the design accent, given by the App so that this layer
    /// holds no colour token (the tint is a SwiftUI `Color`; the import is for
    /// that type only, never a view - Q-12).
    private let tint: Color

    public init(tint: Color) {
        self.tint = tint
    }

    public func authorization() async -> PermissionState {
        Self.word(AlarmManager.shared.authorizationState)
    }

    public func requestAuthorization() async throws -> PermissionState {
        Self.word(try await AlarmManager.shared.requestAuthorization())
    }

    public func entries() async -> [SystemAlarmEntry]? {
        do {
            return try AlarmManager.shared.alarms.map { alarm in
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
        } catch {
            // No event code exists for a failed alarm read (D-121). The run
            // ends instead of planning from an empty list, which would make
            // every running timer look unowned.
            return nil
        }
    }

    public func schedule(title: String, fireDate: Double) async throws -> String {
        let alert = AlarmPresentation.Alert(
            title: LocalizedStringResource("\(title)"),
            secondaryButton: nil,
            secondaryButtonBehavior: nil
        )
        // The tint is a SwiftUI Color, so this one file imports SwiftUI for the
        // type; the App supplies the design accent (Q-12).
        let attributes = AlarmAttributes(
            presentation: AlarmPresentation(alert: alert),
            metadata: TimerAlarmInfo(),
            tintColor: tint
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
