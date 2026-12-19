import SwiftUI

/// The small line marks that the app draws itself. The art set has no icons
/// and SF Symbols are not used (`assets/art/ART-README.md` §3 rule 7), so the
/// few marks a screen needs are shapes, as `FSCheckmark` is.
public enum FSMarkKind: Sendable, CaseIterable {
    /// The saved-recipes control of S-02 (D-02-2).
    case heart
    /// The settings control of S-02 (D-X-78).
    case gear
    /// The floating add control (D-X-79).
    case plus
    /// The way into a card, shown only when the card is a button (D-X-85).
    case chevron
    /// The Expiring Soon card.
    case clock
    /// The Low Stock card.
    case basket
    /// The Almost Empty card.
    case jar
    /// A decoration beside a heading.
    case sparkle
}

/// The path of one mark, drawn in a square and stroked.
public struct FSMarkShape: Shape {
    private let kind: FSMarkKind

    public init(_ kind: FSMarkKind) {
        self.kind = kind
    }

    public func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width
        let h = rect.height
        let center = CGPoint(x: rect.midX, y: rect.midY)
        switch kind {
        case .heart:
            let bottom = CGPoint(x: rect.midX, y: rect.minY + h * 0.9)
            path.move(to: bottom)
            path.addCurve(
                to: CGPoint(x: rect.minX + w * 0.08, y: rect.minY + h * 0.32),
                control1: CGPoint(x: rect.midX - w * 0.35, y: rect.minY + h * 0.55),
                control2: CGPoint(x: rect.minX + w * 0.02, y: rect.minY + h * 0.55)
            )
            path.addCurve(
                to: CGPoint(x: rect.midX, y: rect.minY + h * 0.32),
                control1: CGPoint(x: rect.minX + w * 0.12, y: rect.minY + h * 0.02),
                control2: CGPoint(x: rect.midX - w * 0.2, y: rect.minY + h * 0.05)
            )
            path.addCurve(
                to: CGPoint(x: rect.maxX - w * 0.08, y: rect.minY + h * 0.32),
                control1: CGPoint(x: rect.midX + w * 0.2, y: rect.minY + h * 0.05),
                control2: CGPoint(x: rect.maxX - w * 0.12, y: rect.minY + h * 0.02)
            )
            path.addCurve(
                to: bottom,
                control1: CGPoint(x: rect.maxX - w * 0.02, y: rect.minY + h * 0.55),
                control2: CGPoint(x: rect.midX + w * 0.35, y: rect.minY + h * 0.55)
            )
        case .gear:
            let inner = min(w, h) * 0.22
            let outer = min(w, h) * 0.42
            path.addEllipse(in: CGRect(
                x: center.x - inner, y: center.y - inner,
                width: inner * 2, height: inner * 2
            ))
            for index in 0 ..< 8 {
                let angle = Double(index) / 8 * 2 * Double.pi
                path.move(to: CGPoint(
                    x: center.x + inner * 1.3 * CGFloat(cos(angle)),
                    y: center.y + inner * 1.3 * CGFloat(sin(angle))
                ))
                path.addLine(to: CGPoint(
                    x: center.x + outer * CGFloat(cos(angle)),
                    y: center.y + outer * CGFloat(sin(angle))
                ))
            }
        case .plus:
            path.move(to: CGPoint(x: rect.minX + w * 0.22, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.maxX - w * 0.22, y: rect.midY))
            path.move(to: CGPoint(x: rect.midX, y: rect.minY + h * 0.22))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY - h * 0.22))
        case .chevron:
            path.move(to: CGPoint(x: rect.minX + w * 0.34, y: rect.minY + h * 0.22))
            path.addLine(to: CGPoint(x: rect.minX + w * 0.66, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.minX + w * 0.34, y: rect.maxY - h * 0.22))
        case .clock:
            path.addEllipse(in: rect.insetBy(dx: w * 0.1, dy: h * 0.1))
            path.move(to: center)
            path.addLine(to: CGPoint(x: center.x, y: rect.minY + h * 0.24))
            path.move(to: center)
            path.addLine(to: CGPoint(x: center.x + w * 0.2, y: center.y))
        case .basket:
            path.move(to: CGPoint(x: rect.minX + w * 0.14, y: rect.minY + h * 0.42))
            path.addLine(to: CGPoint(x: rect.maxX - w * 0.14, y: rect.minY + h * 0.42))
            path.addLine(to: CGPoint(x: rect.maxX - w * 0.26, y: rect.maxY - h * 0.12))
            path.addLine(to: CGPoint(x: rect.minX + w * 0.26, y: rect.maxY - h * 0.12))
            path.closeSubpath()
            path.move(to: CGPoint(x: rect.minX + w * 0.34, y: rect.minY + h * 0.42))
            path.addQuadCurve(
                to: CGPoint(x: rect.maxX - w * 0.34, y: rect.minY + h * 0.42),
                control: CGPoint(x: rect.midX, y: rect.minY + h * 0.12)
            )
        case .jar:
            path.addRoundedRect(
                in: CGRect(x: rect.minX + w * 0.24, y: rect.minY + h * 0.36, width: w * 0.52, height: h * 0.54),
                cornerSize: CGSize(width: w * 0.1, height: w * 0.1)
            )
            path.addRect(CGRect(x: rect.minX + w * 0.28, y: rect.minY + h * 0.2, width: w * 0.44, height: h * 0.16))
            path.move(to: CGPoint(x: rect.minX + w * 0.2, y: rect.minY + h * 0.36))
            path.addLine(to: CGPoint(x: rect.maxX - w * 0.2, y: rect.minY + h * 0.36))
        case .sparkle:
            let radius = min(w, h) / 2
            path.move(to: CGPoint(x: center.x, y: center.y - radius))
            path.addQuadCurve(
                to: CGPoint(x: center.x + radius, y: center.y),
                control: CGPoint(x: center.x + radius * 0.14, y: center.y - radius * 0.14)
            )
            path.addQuadCurve(
                to: CGPoint(x: center.x, y: center.y + radius),
                control: CGPoint(x: center.x + radius * 0.14, y: center.y + radius * 0.14)
            )
            path.addQuadCurve(
                to: CGPoint(x: center.x - radius, y: center.y),
                control: CGPoint(x: center.x - radius * 0.14, y: center.y + radius * 0.14)
            )
            path.addQuadCurve(
                to: CGPoint(x: center.x, y: center.y - radius),
                control: CGPoint(x: center.x - radius * 0.14, y: center.y - radius * 0.14)
            )
        }
        return path
    }
}

/// One mark, stroked in a palette colour at a token size, hidden from VoiceOver:
/// a mark never carries a meaning that the text does not.
public struct FSMark: View {
    private let kind: FSMarkKind
    private let tint: FSPaletteColor
    private let size: CGFloat

    public init(_ kind: FSMarkKind, tint: FSPaletteColor = FSPalette.ink, size: CGFloat = FSMetric.iconButtonDrawn) {
        self.kind = kind
        self.tint = tint
        self.size = size
    }

    public var body: some View {
        FSMarkShape(kind)
            .stroke(tint.color, style: StrokeStyle(lineWidth: FSStroke.hair, lineCap: .round, lineJoin: .round))
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}
