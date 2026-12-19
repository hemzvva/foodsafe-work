import FoodSafeCore
import FoodSafeData
import FoodSafeFakes
import FoodSafeFeatures
import Foundation

/// One row of `03-ENGINEERING/fixtures/kitchens.json`, read as the Core harness
/// reads it (`03-ENGINEERING/TESTING.md` §3.2).
struct FixtureRow: Decodable {
    let id: String
    let ingredientId: String?
    let customName: String?
    let quantity: String
    let startingQuantity: String
    let unit: String
    let zone: String
    let expiryDate: String
    let expiryIsEstimate: Bool?
    let addedAt: String
    let notes: String?
}

/// The kit's fixture kitchens, seeded through the Data writer so a Feature
/// test reads exactly the rows that K1 to K8 describe.
@MainActor
enum KitchenFixture {
    /// 2026-04-18, the fixed day of the specs.
    static var today: CalendarDay { CalendarDay(dayNumber: 20_561) }

    static func rows(_ name: String) throws -> [FixtureRow] {
        let file = try JSONDecoder().decode(File.self, from: KitFiles.data("03-ENGINEERING/fixtures/kitchens.json"))
        return file.kitchens[name] ?? []
    }

    static func seed(_ store: KitchenStore, _ name: String, content: ContentBundle) throws {
        for row in try rows(name) {
            let starting = try decimal(row.startingQuantity)
            let added = try store.add(try draft(row, content: content, quantity: starting), at: try epoch(row.addedAt))
            let final = try decimal(row.quantity)
            if final != starting {
                _ = try store.update(id: added.row.id, try draft(row, content: content, quantity: final))
            }
        }
    }

    /// Adds one catalog row, for a case that a kitchen does not hold yet.
    @discardableResult
    static func add(
        _ store: KitchenStore,
        ingredient id: String,
        quantity: Decimal,
        unit: MeasureUnit,
        expiry: CalendarDay,
        isEstimate: Bool = false,
        content: ContentBundle,
        at: Int = 0
    ) throws -> StockRecord {
        let ingredient = content.ingredient(id)
        return try store.add(
            RowDraft(
                ingredientId: id,
                name: ingredient?.name ?? id,
                quantity: quantity,
                unit: unit,
                zone: ingredient?.defaultZone ?? .pantry,
                expiry: expiry,
                isEstimate: isEstimate,
                notes: ""
            ),
            at: at
        )
    }

    private static func draft(_ row: FixtureRow, content: ContentBundle, quantity: Decimal) throws -> RowDraft {
        let ingredient = row.ingredientId.flatMap { content.ingredient($0) }
        return RowDraft(
            ingredientId: ingredient?.id,
            name: ingredient?.name ?? row.customName ?? row.ingredientId ?? "",
            quantity: quantity,
            unit: try unit(row.unit),
            zone: try zone(row.zone),
            expiry: try day(row.expiryDate),
            isEstimate: row.expiryIsEstimate ?? false,
            notes: row.notes ?? ""
        )
    }

    static func day(_ text: String) throws -> CalendarDay {
        guard let day = CalendarDay(iso: text) else { throw KitchenFixtureError.bad("day \(text)") }
        return day
    }

    static func decimal(_ text: String) throws -> Decimal {
        guard let value = DecimalSupport.parseDecimal(text) else {
            throw KitchenFixtureError.bad("decimal \(text)")
        }
        return value
    }

    static func unit(_ text: String) throws -> MeasureUnit {
        guard let unit = MeasureUnit(rawValue: text) else { throw KitchenFixtureError.bad("unit \(text)") }
        return unit
    }

    static func zone(_ text: String) throws -> StorageZone {
        guard let zone = StorageZone(rawValue: text) else { throw KitchenFixtureError.bad("zone \(text)") }
        return zone
    }

    /// The epoch seconds of a UTC instant such as `2026-04-10T08:01:00Z`.
    static func epoch(_ text: String) throws -> Int {
        let day = try day(String(text.prefix(10)))
        let scalars = Array(text.unicodeScalars)
        guard scalars.count == 20, scalars[10] == "T", scalars[13] == ":",
              scalars[16] == ":", scalars[19] == "Z"
        else { throw KitchenFixtureError.bad("instant \(text)") }
        func two(_ index: Int) throws -> Int {
            let high = scalars[index]
            let low = scalars[index + 1]
            guard ("0"..."9").contains(high), ("0"..."9").contains(low) else {
                throw KitchenFixtureError.bad("instant \(text)")
            }
            return Int(high.value - 48) * 10 + Int(low.value - 48)
        }
        let seconds = try two(11) * 3600 + two(14) * 60 + two(17)
        return day.dayNumber * 86_400 + seconds
    }

    private struct File: Decodable {
        let kitchens: [String: [FixtureRow]]
        let today: String
    }
}

enum KitchenFixtureError: Error {
    case bad(String)
}

/// A Home model over an in-memory store, with its fakes kept for assertions.
@MainActor
struct HomeFixture {
    let model: HomeModel
    let store: KitchenStore
    let router: AppRouter
    let clock: FakeClock
    let content: ContentBundle
}

@MainActor
enum HomeTestSupport {
    static func make(
        kitchen: String? = nil,
        content: ContentBundle? = nil,
        clock: FakeClock? = nil,
        router: AppRouter? = nil,
        commit: CommitBox? = nil
    ) throws -> HomeFixture {
        let content = try content ?? FeatureSupport.content()
        let store = try FeatureSupport.store(content: content, commit: commit ?? CommitBox())
        if let kitchen {
            try KitchenFixture.seed(store, kitchen, content: content)
        }
        let clock = clock ?? FeatureSupport.clock()
        let router = router ?? AppRouter()
        let model = HomeModel(content: content, store: store, clock: clock, router: router)
        model.refresh()
        // S-12 reads its own list when it opens; a test that asks it directly
        // does the same.
        model.useFirst.refresh()
        return HomeFixture(model: model, store: store, router: router, clock: clock, content: content)
    }
}
