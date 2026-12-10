#if DEBUG
import Foundation
import SwiftUI

/// The debug-only design gallery of T-01: every component in its states, at the
/// default text size and again at the largest accessibility size, with the tilt
/// on and off (`DESIGN-SYSTEM.md` §6). The app shows it for the launch argument
/// `-FoodSafeGallery`; the UI job saves its screenshot as an artifact.
public struct DesignGalleryView: View {
    /// The launch argument that asks for the gallery.
    public static let launchArgument = "-FoodSafeGallery"

    /// Whether this launch asked for the gallery.
    public static var isRequested: Bool {
        ProcessInfo.processInfo.arguments.contains(launchArgument)
    }

    @State private var tiltEnabled = true

    public init() {}

    public var body: some View {
        FSMotionScope {
            ScrollView {
                VStack(alignment: .leading, spacing: FSSpace.section) {
                    HStack {
                        FSTiltText("Design gallery", .screenTitle, angle: FSTilt.screenTitle(0))
                        Spacer()
                        Toggle("Tilt", isOn: $tiltEnabled)
                            .font(FSTextRole.label.font())
                            .foregroundStyle(FSPalette.ink.color)
                            .fixedSize()
                    }
                    DesignGalleryShowcase(tiltEnabled: tiltEnabled)
                    FSSectionHeader("Largest accessibility size", order: 1)
                    DesignGalleryShowcase(tiltEnabled: tiltEnabled)
                        .dynamicTypeSize(.accessibility5)
                }
                .padding(FSSpace.inset)
            }
            .background(FSPaperBackground())
            .environment(\.haptics, NoHaptics())
            .preferredColorScheme(.light)
        }
    }
}
#endif
