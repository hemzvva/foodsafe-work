import FoodSafeCore
import FoodSafeData
import FoodSafeServices
import Observation

/// The state and actions of S-14 Starter picker (SURFACE-SPECS S-14,
/// D-14-1, D-14-2).
///
/// The tiles are the catalog's starter ingredients grouped by category
/// (R-14-1). `add` writes every pick through `KitchenStore.applyStarter`, which
/// builds each row with Core's `StarterList` (B-20), and `skip` answers without
/// a row. The reminder switch asks for the notification permission where the
/// person turns it on (R-14-4, R-00-10).
@MainActor
@Observable
public final class StarterModel {
    /// One tappable ingredient of a section.
    public struct Tile: Identifiable, Equatable, Sendable {
        public let ingredient: Ingredient
        public var isSelected: Bool
        public var id: String { ingredient.id }
    }

    /// One category with at least one starter ingredient.
    public struct Section: Identifiable, Equatable, Sendable {
        public let category: IngredientCategory
        public let title: String
        public var tiles: [Tile]
        public var id: String { category.rawValue }
    }

    /// The sections in R-00-9's category order.
    public private(set) var sections: [Section]
    /// The reminder switch; off at the start (R-14-4).
    public private(set) var reminderEnabled = false
    /// E-09 under the reminder row, only after a refusal.
    public private(set) var reminderNote: String?
    /// E-06 above the buttons.
    public private(set) var errorText: String?
    /// True while a write runs, so a second tap cannot start another.
    public private(set) var isWorking = false
    /// The time text of the reminder line, from the system's time format.
    public let reminderTimeText: String

    private let store: KitchenStore
    private let digest: any DigestService
    private let clock: any AppClock
    private let calendar: DayCalendar
    private let onFinished: @MainActor () -> Void
    private let openSettings: @MainActor () -> Void

    public init(
        content: ContentBundle,
        store: KitchenStore,
        digest: any DigestService,
        clock: any AppClock,
        calendar: DayCalendar,
        timeText: (Int) -> String,
        openSettings: @escaping @MainActor () -> Void = {},
        onFinished: @escaping @MainActor () -> Void = {}
    ) {
        self.store = store
        self.digest = digest
        self.clock = clock
        self.calendar = calendar
        self.onFinished = onFinished
        self.openSettings = openSettings
        reminderTimeText = timeText(Policy.defaultReminderMinute)
        sections = Self.makeSections(from: content)
    }

    /// R-14-1: the starter ingredients by category, in R-00-9's order, and
    /// within a group by name in lower case and then by id.
    static func makeSections(from content: ContentBundle) -> [Section] {
        let starters = content.ingredients.filter(\.isStarter)
        var result: [Section] = []
        for category in IngredientCategory.allCases {
            let group = starters
                .filter { $0.category == category }
                .sorted { a, b in
                    let nameA = SortKey(lowercasing: a.name)
                    let nameB = SortKey(lowercasing: b.name)
                    if nameA != nameB { return nameA < nameB }
                    return SortKey(verbatim: a.id) < SortKey(verbatim: b.id)
                }
            guard !group.isEmpty else { continue }
            result.append(Section(
                category: category,
                title: Copy.s14.category(category),
                tiles: group.map { Tile(ingredient: $0, isSelected: false) }
            ))
        }
        return result
    }

    /// Every selected ingredient, in section order.
    public var selectedIngredients: [Ingredient] {
        sections.flatMap { section in
            section.tiles.filter(\.isSelected).map(\.ingredient)
        }
    }

    /// The number of selected tiles.
    public var selectedCount: Int {
        sections.reduce(0) { count, section in count + section.tiles.filter(\.isSelected).count }
    }

    /// The primary button's title (R-00-1, D-14-1).
    public var addTitle: String {
        selectedCount == 0 ? Copy.s14.addToKitchen : Copy.s14.addMany(selectedCount)
    }

    /// The line under the reminder switch, with the default minute of B-17.
    public var reminderLine: String {
        Copy.s14.reminderLine(reminderTimeText)
    }

    /// Selects or deselects one tile.
    public func toggle(_ ingredientId: String) {
        for section in sections.indices {
            for tile in sections[section].tiles.indices where sections[section].tiles[tile].ingredient.id == ingredientId {
                sections[section].tiles[tile].isSelected.toggle()
                return
            }
        }
    }

    /// Turns the reminder on or off (R-14-4). Turning it on asks for the
    /// permission; a refusal puts the switch back and shows E-09. The granted
    /// setting is stored at once, not when `add` runs.
    public func setReminder(_ on: Bool) async {
        guard on != reminderEnabled else { return }
        guard on else {
            reminderEnabled = false
            reminderNote = nil
            do {
                try store.setReminder(enabled: false, minute: Policy.defaultReminderMinute)
            } catch {
                errorText = Copy.saveFailed
            }
            return
        }
        var permission = await digest.authorization()
        if permission == .notDetermined {
            permission = await digest.requestAuthorization()
        }
        guard permission == .authorized else {
            reminderEnabled = false
            if permission == .denied { reminderNote = Copy.notificationsOff }
            return
        }
        do {
            try store.setReminder(enabled: true, minute: Policy.defaultReminderMinute)
            reminderEnabled = true
            reminderNote = nil
            errorText = nil
        } catch {
            reminderEnabled = false
            errorText = Copy.saveFailed
        }
    }

    /// The button of E-09: opens the app's page in Settings.
    public func openSystemSettings() {
        openSettings()
    }

    /// Writes the picks as starter rows (R-14-2), makes the reminder's plan
    /// after the rows are added (R-14-4), and shows the tabs. A failed write
    /// keeps the selection and shows E-06 (R-14-6).
    public func add() async {
        let selected = selectedIngredients
        guard !selected.isEmpty else { return }
        await write(selected: selected)
    }

    /// Sets `starterDone` and writes no row (R-14-3).
    public func skip() async {
        await write(selected: [])
    }

    private func write(selected: [Ingredient]) async {
        guard !isWorking else { return }
        isWorking = true
        defer { isWorking = false }
        let today = clock.today()
        let at = Self.epoch(clock.now())
        do {
            // The rows before, read first so a failed read is E-06 and not a
            // half-applied starter list.
            let before = try store.stock().map(\.row)
            try store.applyStarter(selected, today: today, at: at)
            if reminderEnabled {
                let added = selected.map {
                    StarterList.row(for: $0, today: today, id: "", addedAt: at)
                }
                await digest.replace(
                    rows: before + added,
                    today: today,
                    nowMinute: calendar.minuteOfDay(for: clock.now()),
                    reminderMinute: Policy.defaultReminderMinute,
                    enabled: true
                )
            }
            errorText = nil
            onFinished()
        } catch {
            errorText = Copy.saveFailed
        }
    }

    /// The whole seconds of an instant, never a trap on a bad clock (C-8).
    static func epoch(_ now: Double) -> Int {
        guard now.isFinite else { return 0 }
        return Int(min(max(now, 0), Double(Int.max / 2)))
    }
}
