import SwiftUI

#if DEBUG
import FoodSafeFeatures
#endif

/// The entry point of the app.
///
/// This is the scaffolding of card T-00: one window with one line of text, or
/// the design gallery of T-01 for its launch argument. Card T-12 replaces it
/// with the shell, the launch order and the first run.
@main
struct FoodSafeApp: App {
    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if DesignGalleryView.isRequested {
                DesignGalleryView()
            } else {
                Text("FoodSafe")
            }
            #else
            Text("FoodSafe")
            #endif
        }
    }
}
