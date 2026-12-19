import SwiftUI

/// The primary button: `green` fill, `greenStroke` edge at a hairline, the
/// `button` role in `onGreen`, 56 points high and as wide as its container
/// (`DESIGN-SYSTEM.md` §3). Pressed, it moves down one point and darkens.
public struct FSPrimaryButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(FSTextRole.button.font())
            .foregroundStyle(FSPalette.onGreen.color)
            .frame(maxWidth: .infinity, minHeight: FSMetric.primaryButtonMinHeight)
            .background {
                Capsule()
                    .fill(FSPalette.green.color)
                    .brightness(configuration.isPressed ? FSPress.darken : 0)
            }
            .overlay {
                Capsule().strokeBorder(FSPalette.greenStroke.color, lineWidth: FSStroke.hair)
            }
            .offset(y: configuration.isPressed ? FSPress.offset : 0)
            .contentShape(Capsule())
    }
}

/// The secondary button: `card` fill, `lineStrong` edge, `ink` label, 48 high.
/// Pressed, the fill becomes the `cardSunk` of the pressed state.
public struct FSSecondaryButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(FSTextRole.button.font())
            .foregroundStyle(FSPalette.ink.color)
            .frame(maxWidth: .infinity, minHeight: FSMetric.secondaryButtonMinHeight)
            .background {
                Capsule().fill(
                    configuration.isPressed ? FSPalette.cardSunk.color : FSPalette.card.color
                )
            }
            .overlay {
                Capsule().strokeBorder(FSPalette.lineStrong.color, lineWidth: FSStroke.hair)
            }
            .offset(y: configuration.isPressed ? FSPress.offset : 0)
            .contentShape(Capsule())
    }
}

/// A text button such as Skip, Cancel or See all: the `secondaryAction` role
/// in `greenDeep`, with no fill.
public struct FSTextButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(FSTextRole.secondaryAction.font())
            .foregroundStyle(FSPalette.greenDeep.color)
            .frame(minHeight: FSMetric.minimumTap)
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? FSPress.dimmedOpacity : 1)
    }
}

extension ButtonStyle where Self == FSPrimaryButtonStyle {
    public static var fsPrimary: FSPrimaryButtonStyle { FSPrimaryButtonStyle() }
}

extension ButtonStyle where Self == FSSecondaryButtonStyle {
    public static var fsSecondary: FSSecondaryButtonStyle { FSSecondaryButtonStyle() }
}

extension ButtonStyle where Self == FSTextButtonStyle {
    public static var fsText: FSTextButtonStyle { FSTextButtonStyle() }
}

/// A card or a row that is a button keeps its drawn look and shows the press
/// of `DESIGN-SYSTEM.md` §3: one point down, a little dimmer (D-X-85).
public struct FSPlainPressButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? FSPress.dimmedOpacity : 1)
            .offset(y: configuration.isPressed ? FSPress.offset : 0)
    }
}

extension ButtonStyle where Self == FSPlainPressButtonStyle {
    public static var fsPlainPress: FSPlainPressButtonStyle { FSPlainPressButtonStyle() }
}
