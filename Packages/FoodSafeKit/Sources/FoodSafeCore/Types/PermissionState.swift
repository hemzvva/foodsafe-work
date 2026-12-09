/// The state of a system permission, as the app shows it.
public enum PermissionState: String, Sendable, CaseIterable, Equatable {
    case authorized, denied, notDetermined
}
