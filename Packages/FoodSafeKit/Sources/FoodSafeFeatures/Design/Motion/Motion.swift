import SwiftUI

/// The curve of a motion token (`02-DESIGN/MOTION-AND-HAPTICS.md` §2).
public enum FSAnimationCurve: Sendable, Equatable {
    case easeOut
    case easeInOut
    case linear
    case spring(response: Double, dampingFraction: Double)

    /// The SwiftUI animation of the curve.
    public var animation: Animation {
        switch self {
        case .easeOut: .easeOut
        case .easeInOut: .easeInOut
        case .linear: .linear
        case let .spring(response, dampingFraction):
            .spring(response: response, dampingFraction: dampingFraction)
        }
    }
}

/// What a movement becomes when Reduce Motion is on: a short cross-fade, or
/// nothing at all (`MOTION-AND-HAPTICS.md` §1 rule 4).
public enum FSReduceMotionSubstitute: Sendable, Equatable {
    case fade
    case none
}

/// The resolved form of a motion token at the current Reduce Motion setting.
public struct FSResolvedMotion: Sendable, Equatable {
    public let duration: Double
    public let curve: FSAnimationCurve
    /// The token's own id, or `fade`, or `none`.
    public let token: FSMotionToken

    /// The SwiftUI animation, or nil when nothing moves.
    public var animation: Animation? {
        token == .none ? nil : curve.animation
    }
}

/// The motion tokens of `MOTION-AND-HAPTICS.md` §2. A surface uses a token and
/// never a number. `none` is the substitute of a movement that must stop.
public enum FSMotionToken: String, Sendable, CaseIterable {
    case quick
    case standard
    case slow
    case spring
    case fade
    case none

    public var duration: Double {
        switch self {
        case .quick: 0.18
        case .standard: 0.32
        case .slow: 0.5
        case .spring: 0.4
        case .fade: 0.15
        case .none: 0
        }
    }

    public var curve: FSAnimationCurve {
        switch self {
        case .quick, .slow: .easeOut
        case .standard: .easeInOut
        case .spring: .spring(response: 0.4, dampingFraction: 0.82)
        case .fade: .linear
        case .none: .linear
        }
    }

    /// The substitute when Reduce Motion is on. Every movement of the
    /// catalogue is replaced by a fade; a token resolves to none only when it
    /// is already `none`.
    public var reduceMotion: FSReduceMotionSubstitute {
        self == .none ? .none : .fade
    }
}

/// Resolves a motion token for the current Reduce Motion setting.
public enum FSMotion {
    /// M-04: the delay between two cards that rise in.
    public static let stagger = 0.04

    /// The token as it plays: itself, or the cross-fade, or nothing.
    public static func resolve(_ token: FSMotionToken, reduceMotion: Bool) -> FSResolvedMotion {
        guard reduceMotion else {
            return FSResolvedMotion(duration: token.duration, curve: token.curve, token: token)
        }
        switch token.reduceMotion {
        case .fade:
            return FSResolvedMotion(duration: FSMotionToken.fade.duration, curve: .linear, token: .fade)
        case .none:
            return FSResolvedMotion(duration: 0, curve: .linear, token: .none)
        }
    }

    /// The animation of a token, or nil when Reduce Motion turns it off.
    public static func animation(_ token: FSMotionToken, reduceMotion: Bool) -> Animation? {
        resolve(token, reduceMotion: reduceMotion).animation
    }

    /// The transition of a movement: the movement itself when it has one, and
    /// the fade or nothing under Reduce Motion.
    public static func transition(_ token: FSMotionToken, reduceMotion: Bool) -> AnyTransition {
        guard reduceMotion else { return token.transition }
        return token.reduceMotion == .fade ? .opacity : .identity
    }
}

extension FSMotionToken {
    /// The transition that the token animates, for the movements of T-01.
    var transition: AnyTransition {
        switch self {
        case .spring: .scale(scale: 0.96).combined(with: .opacity)
        case .fade, .none: .opacity
        case .quick, .standard, .slow: .opacity
        }
    }
}
