import FoodSafeFeatures
import FoodSafeServices
import SwiftUI

/// What the app shows: the launch surfaces, then the tabs, with the scene's
/// activation work wired to the launch router (ARCHITECTURE §5).
struct AppRootView: View {
    let launch: LaunchRouter
    let haptics: any Haptics

    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        FSMotionScope {
            content
                .environment(\.haptics, haptics)
                .preferredColorScheme(.light)
        }
        .task { await launch.launch() }
        .task { await launch.observeDayChanges() }
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active {
                Task { await launch.sceneBecameActive() }
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch launch.surface {
        case .loading:
            FSPaperBackground()
        case .welcome:
            if let model = launch.welcome {
                WelcomeView(model: model)
            } else {
                FSPaperBackground()
            }
        case .starter:
            if let model = launch.starter {
                StarterView(model: model)
            } else {
                FSPaperBackground()
            }
        case .tabs:
            if let home = launch.home {
                RootTabs(router: launch.tabs, home: home)
            } else {
                FSPaperBackground()
            }
        case .dataProblem:
            problem
        }
    }

    @ViewBuilder
    private var problem: some View {
        if let model = launch.problem {
            NavigationStack {
                DataProblemView(model: model)
                    .navigationDestination(isPresented: reportShown) {
                        if let report = launch.report {
                            ReportProblemView(record: report)
                        }
                    }
            }
        } else {
            FSPaperBackground()
        }
    }

    private var reportShown: Binding<Bool> {
        Binding(
            get: { launch.isReportShown },
            set: { launch.isReportShown = $0 }
        )
    }
}
