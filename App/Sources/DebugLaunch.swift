#if DEBUG
import FoodSafeCore
import FoodSafeData
import FoodSafeServices
import Foundation
import os

/// The launch arguments of a debug build (ARCHITECTURE §7): `-FoodSafeUITest`
/// wires the fakes and the in-memory store, and `-FoodSafeKitchen <name>`
/// chooses the kitchen it holds (K1 to K8 of `03-ENGINEERING/fixtures/kitchens.json`,
/// or `empty`). Without `-FoodSafeUITest` the app is the real one.
struct DebugLaunch {
    static let uiTestArgument = "-FoodSafeUITest"
    static let kitchenArgument = "-FoodSafeKitchen"

    let isUITest: Bool
    let kitchen: String

    init(arguments: [String] = ProcessInfo.processInfo.arguments) {
        isUITest = arguments.contains(Self.uiTestArgument)
        kitchen = Self.value(of: Self.kitchenArgument, in: arguments) ?? "empty"
    }

    private static func value(of name: String, in arguments: [String]) -> String? {
        guard let index = arguments.firstIndex(of: name), arguments.indices.contains(index + 1) else {
            return nil
        }
        return arguments[index + 1]
    }
}

/// One row of `kitchens.json`, with the fields the fixture writes.
struct DebugKitchenRow: Decodable {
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

/// The rows of each named kitchen, read from the fixture that a Debug build
/// copies into the app bundle.
@MainActor
enum DebugKitchen {
    /// The rows of `name`; `empty` is the empty kitchen. A kitchen missing from
    /// the fixture (K4 is absent today) is empty rather than an error.
    static func rows(named name: String, bundle: Bundle = .main) throws -> [DebugKitchenRow] {
        guard name != "empty" else { return [] }
        guard let url = bundle.url(forResource: "kitchens", withExtension: "json") else {
            throw DebugLaunchError.missingKitchens
        }
        let file = try JSONDecoder().decode(DebugKitchenFile.self, from: Data(contentsOf: url))
        return file.kitchens[name] ?? []
    }

    /// Adds every row of the kitchen, keeping the fixture's id, starting
    /// quantity and added-at. A named kitchen also starts past S-01 and S-14,
    /// so a UI test of a surface lands on the tabs; `empty` stays a first run.
    static func seed(
        _ store: KitchenStore,
        content: ContentBundle,
        rows: [DebugKitchenRow],
        kitchen: String,
        clock: any AppClock
    ) throws {
        for row in rows {
            let starting = try decimal(row.startingQuantity)
            let added = try store.add(try draft(row, content: content, quantity: starting), at: try epoch(row.addedAt))
            let final = try decimal(row.quantity)
            if final != starting {
                _ = try store.update(id: added.row.id, try draft(row, content: content, quantity: final))
            }
        }
        guard kitchen != "empty" else { return }
        try store.applyStarter([], today: clock.today(), at: CompositionRoot.epoch(clock.now()))
        try store.setWelcomeDone()
    }

    private static func draft(
        _ row: DebugKitchenRow,
        content: ContentBundle,
        quantity: Decimal
    ) throws -> RowDraft {
        guard let unit = MeasureUnit(rawValue: row.unit) else { throw DebugLaunchError.badUnit(row.unit) }
        guard let zone = StorageZone(rawValue: row.zone) else { throw DebugLaunchError.badZone(row.zone) }
        guard let expiry = CalendarDay(iso: row.expiryDate) else { throw DebugLaunchError.badDay(row.expiryDate) }
        // The fixture was written against C1, whose ids are short (`chicken`);
        // the shipped content may use another id or an alias (`chicken-breast`,
        // alias `chicken`). A name that matches nothing becomes an own item, so
        // a debug kitchen always holds its rows.
        let ingredient = ingredient(for: row.ingredientId, in: content)
        return RowDraft(
            ingredientId: ingredient?.id,
            name: ingredient?.name ?? row.customName ?? row.ingredientId ?? "",
            quantity: quantity,
            unit: unit,
            zone: zone,
            expiry: expiry,
            isEstimate: row.expiryIsEstimate ?? false,
            notes: row.notes ?? ""
        )
    }

    /// The catalog ingredient of an id, exactly or by one of its aliases.
    private static func ingredient(for id: String?, in content: ContentBundle) -> Ingredient? {
        guard let id else { return nil }
        if let exact = content.ingredient(id) { return exact }
        let lowered = id.lowercased()
        return content.ingredients.first { ingredient in
            ingredient.aliases.contains { $0.lowercased() == lowered }
        }
    }

    private static func decimal(_ text: String) throws -> Decimal {
        guard let value = DecimalSupport.parseDecimal(text) else { throw DebugLaunchError.badQuantity(text) }
        return value
    }

    private static func epoch(_ text: String) throws -> Int {
        guard let date = try? Date(text, strategy: .iso8601) else {
            throw DebugLaunchError.badAddedAt(text)
        }
        return CompositionRoot.epoch(date.timeIntervalSince1970)
    }

    private struct DebugKitchenFile: Decodable {
        let kitchens: [String: [DebugKitchenRow]]
    }
}

/// Hands the fixture's row ids to the store in order, then makes UUIDs.
final class DebugIds: Sendable {
    private let state: OSAllocatedUnfairLock<[String]>

    init(_ ids: [String]) {
        state = OSAllocatedUnfairLock(initialState: ids)
    }

    func next() -> String {
        state.withLock { ids in
            if ids.isEmpty { return UUID().uuidString.lowercased() }
            return ids.removeFirst()
        }
    }
}

/// A debug kitchen that cannot be read or written.
enum DebugLaunchError: Error, Equatable {
    case missingKitchens
    case badUnit(String)
    case badZone(String)
    case badDay(String)
    case badQuantity(String)
    case badAddedAt(String)
}
#endif
