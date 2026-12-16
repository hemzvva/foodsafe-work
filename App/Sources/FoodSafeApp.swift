import FoodSafeFeatures
import SwiftUI

/// The entry point of the app: the composition root, the launch router and the
/// window. Under `#if DEBUG` the design gallery replaces them for its launch
/// argument (ARCHITECTURE §5, §7).
@main
struct FoodSafeApp: App {
    @State private var root: CompositionRoot
    @State private var launch: LaunchRouter

    init() {
        let root = CompositionRoot()
        _root = State(initialValue: root)
        _launch = State(initialValue: LaunchRouter(environment: root.environment))
    }

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if DesignGalleryView.isRequested {
                DesignGalleryView()
            } else {
                AppRootView(launch: launch, haptics: root.haptics)
            }
            #else
            AppRootView(launch: launch, haptics: root.haptics)
            #endif
        }
    }
}
