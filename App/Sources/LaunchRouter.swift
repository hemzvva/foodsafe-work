import FoodSafeCore
import FoodSafeData
import FoodSafeFeatures
import FoodSafeServices
import Observation

/// The first surface of the app and the launch sequence (ARCHITECTURE §5,
/// N-08): open the content and the store, run the alarm plan, then show
/// S-18, S-01, S-14 or the tabs.
///
/// S-18's `Try again` runs the same steps again (R-18-3). The scene-active work
/// refreshes the day, discards an idle session, runs the alarm plan and remakes
/// the daily reminder (step 6).
@MainActor
@Observable
final class LaunchRouter {
    /// The one surface on screen.
    enum Surface: Equatable {
        case loading
        case welcome
        case starter
        case tabs
        case dataProblem(DataProblemVariant)
    }

    private(set) var surface: Surface = .loading
    private(set) var welcome: WelcomeModel?
    private(set) var starter: StarterModel?
    private(set) var problem: DataProblemModel?
    /// The report that S-18's `Report a problem` builds (R-18-4).
    private(set) var report: ReportRecord?
    /// Whether the report is pushed above S-18.
    var isReportShown = false
    let tabs: AppRouter
    let appModel: AppModel
    /// S-02 and its S-12, once the store and the content are open.
    private(set) var home: HomeModel?

    private let environment: LaunchEnvironment
    private var store: KitchenStore?
    private var content: ContentBundle?
    private var alarmRunner: (any AlarmRunning)?
    private var hasLoggedLaunch = false
    private var isLaunching = false

    init(environment: LaunchEnvironment) {
        self.environment = environment
        tabs = AppRouter()
        appModel = AppModel(clock: environment.clock)
    }

    /// The launch steps, once. The diagnostics subscriber starts here and is
    /// never started twice (ARCHITECTURE §5 step 1).
    func launch() async {
        guard !isLaunching else { return }
        isLaunching = true
        defer { isLaunching = false }
        environment.diagnosticsSource.start()
        _ = await openEverything()
    }

    /// ARCHITECTURE §5 step 6, whenever the scene becomes active.
    func sceneBecameActive() async {
        if !hasLoggedLaunch {
            hasLoggedLaunch = true
            await environment.sink.record(.appLaunch)
        }
        appModel.refreshToday()
        home?.refresh()
        guard let store else { return }
        do {
            _ = try store.discardSessionIfIdle(now: environment.clock.now())
            await alarmRunner?.run()
            try await makeDigest(store)
        } catch {
            await releaseStore()
            await showProblem(.store)
        }
    }

    /// R-00-7 and E-08: the day changed while the app is open. Every day-based
    /// text, count and order recomputes from `today`; the reminder is remade.
    func observeDayChanges() async {
        for await _ in environment.clock.dayChanges() {
            appModel.refreshToday()
            home?.refresh()
            guard let store else { continue }
            do {
                try await makeDigest(store)
            } catch {
                await releaseStore()
                await showProblem(.store)
            }
        }
    }

    // MARK: - The steps

    /// Opens everything and shows the route of N-08; true when it is not S-18.
    private func openEverything() async -> Bool {
        var contentFailed = false
        var storeFailed = false
        var welcomeDone = false
        var starterDone = false

        let loaded: ContentBundle?
        do {
            loaded = try environment.contentLoader()
            content = loaded
        } catch {
            contentFailed = true
            content = nil
            loaded = nil
            await environment.sink.record(.contentLoadFail, error.code)
            await releaseStore()
        }

        if let loaded {
            do {
                let opened = try environment.storeOpener(loaded)
                store = opened
                home = HomeModel(content: loaded, store: opened, clock: environment.clock, router: tabs)
                _ = try opened.discardSessionIfIdle(now: environment.clock.now())
                let runner = environment.makeAlarmRunner(opened, loaded)
                alarmRunner = runner
                await runner.start()
                await runner.run()
                let settings = try opened.settings()
                welcomeDone = settings.welcomeDone
                starterDone = settings.starterDone
            } catch {
                storeFailed = true
                await releaseStore()
            }
        }

        let route = LaunchRoute.decide(
            contentFailed: contentFailed,
            storeFailed: storeFailed,
            welcomeDone: welcomeDone,
            starterDone: starterDone
        )
        if case let .dataProblem(variant) = route {
            await showProblem(variant)
            return false
        }
        show(route)
        return true
    }

    private func show(_ route: LaunchRoute) {
        problem = nil
        switch route {
        case .dataProblem(let variant):
            surface = .dataProblem(variant)
        case .welcome:
            showWelcome()
        case .starter:
            showStarter()
        case .tabs:
            welcome = nil
            starter = nil
            surface = .tabs
        }
    }

    private func showWelcome() {
        guard let store else { return }
        welcome = WelcomeModel(store: store) { [weak self] in
            self?.showStarter()
        }
        starter = nil
        surface = .welcome
    }

    private func showStarter() {
        guard let store, let content else { return }
        starter = StarterModel(
            content: content,
            store: store,
            digest: environment.digest,
            clock: environment.clock,
            calendar: environment.calendar,
            timeText: environment.timeText,
            openSettings: environment.openSettings,
            onFinished: { [weak self] in self?.surface = .tabs }
        )
        welcome = nil
        surface = .starter
    }

    /// S-18 with its two controls; a retry runs the launch steps again.
    private func showProblem(_ variant: DataProblemVariant) async {
        // A retry that fails keeps its own model: it is the one that shows the
        // `still` line when the steps return (R-18-3).
        if problem?.variant != variant {
            let lines = await environment.logLines()
            problem = DataProblemModel(
                variant: variant,
                eventLines: lines,
                retry: { [weak self] in
                    guard let self else { return false }
                    return await self.openEverything()
                },
                onReport: { [weak self] record in
                    self?.report = record
                    self?.isReportShown = true
                }
            )
        }
        welcome = nil
        starter = nil
        surface = .dataProblem(variant)
    }

    private func releaseStore() async {
        await alarmRunner?.stop()
        alarmRunner = nil
        store = nil
        home = nil
    }

    /// Replaces the reminder's requests for the current kitchen (B-17).
    private func makeDigest(_ store: KitchenStore) async throws {
        let settings = try store.settings()
        let rows = try store.stock().map(\.row)
        await environment.digest.replace(
            rows: rows,
            today: environment.clock.today(),
            nowMinute: environment.calendar.minuteOfDay(for: environment.clock.now()),
            reminderMinute: settings.reminderMinute,
            enabled: settings.reminderEnabled
        )
    }
}
