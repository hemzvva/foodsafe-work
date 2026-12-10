import FoodSafeCore
import UserNotifications

extension PermissionState {
    /// The word of a notification authorization status, or nil for
    /// provisional, ephemeral and any later case (FIELD-QUALITY §3.3).
    public init?(notification status: UNAuthorizationStatus) {
        switch status {
        case .authorized: self = .authorized
        case .denied: self = .denied
        case .notDetermined: self = .notDetermined
        case .provisional, .ephemeral: return nil
        @unknown default: return nil
        }
    }
}
