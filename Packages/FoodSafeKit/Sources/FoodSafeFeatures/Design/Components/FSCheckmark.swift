import SwiftUI

/// A tick drawn with two strokes, for the selected starter tile (M-02).
///
/// The design system has no icon font and SF Symbols are not used
/// (CODING-STANDARDS X-16), so the few marks the app needs are shapes.
public struct FSCheckmark: Shape {
    public init() {}

    public func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + rect.width * 0.12, y: rect.minY + rect.height * 0.52))
        path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.4, y: rect.minY + rect.height * 0.8))
        path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.88, y: rect.minY + rect.height * 0.18))
        return path
    }
}
