/// The lower-case word that `state.invalid` carries, one case per place where
/// the code meets a state the rules exclude (DATA-MODEL §4, §7).
public enum StateCheck: String, Sendable, CaseIterable {
    case row
    case event
    case session
    case timer
    case settings
    case saved
}
