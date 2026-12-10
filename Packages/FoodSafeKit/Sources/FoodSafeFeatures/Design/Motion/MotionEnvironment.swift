import SwiftUI

/// The one place that reads the system's Reduce Motion setting. Every motion
/// helper reads `fsReduceMotion` from the environment instead, so a test can
/// set it without a running system (`MOTION-AND-HAPTICS.md` §6).
public struct FSMotionScope<Content: View>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        content.environment(\.fsReduceMotion, reduceMotion)
    }
}

private struct FSReduceMotionKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// True when the system asks for less motion, as read once by `FSMotionScope`.
    public var fsReduceMotion: Bool {
        get { self[FSReduceMotionKey.self] }
        set { self[FSReduceMotionKey.self] = newValue }
    }
}

/// Animates a change with a motion token, or with its Reduce Motion substitute.
public struct FSMotionModifier<Value: Equatable>: ViewModifier {
    private let token: FSMotionToken
    private let value: Value

    @Environment(\.fsReduceMotion) private var reduceMotion

    public init(_ token: FSMotionToken, value: Value) {
        self.token = token
        self.value = value
    }

    public func body(content: Content) -> some View {
        content.animation(FSMotion.animation(token, reduceMotion: reduceMotion), value: value)
    }
}

extension View {
    /// Animates a change with a motion token of the catalogue.
    public func fsMotion(_ token: FSMotionToken, value: some Equatable) -> some View {
        modifier(FSMotionModifier(token, value: value))
    }

    /// Gives a view the transition of a motion token, with its substitute.
    public func fsTransition(_ token: FSMotionToken) -> some View {
        modifier(FSTransitionModifier(token: token))
    }
}

private struct FSTransitionModifier: ViewModifier {
    let token: FSMotionToken

    @Environment(\.fsReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.transition(FSMotion.transition(token, reduceMotion: reduceMotion))
    }
}
