import FoodSafeCore
import Foundation

/// One row of `kitchens.json`, as the Core harness reads it
/// (`Tests/FoodSafeCoreTests/Support/Fixtures.swift`).
struct KitchenFixture: Decodable {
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

    /// The `Row` that the Core harness builds for this entry.
    func row(content: ContentBundle) throws -> Row {
        let name = ingredientId.flatMap { content.ingredient($0)?.name } ?? customName ?? ""
        guard let unit = MeasureUnit(rawValue: unit) else { throw FixtureError.bad("unit \(unit)") }
        guard let zone = StorageZone(rawValue: zone) else { throw FixtureError.bad("zone \(zone)") }
        return Row(
            id: id,
            ingredientId: ingredientId,
            name: name,
            quantity: try KitchenFixtures.decimal(quantity),
            startingQuantity: try KitchenFixtures.decimal(startingQuantity),
            unit: unit,
            zone: zone,
            expiry: try KitchenFixtures.day(expiryDate),
            addedAt: try KitchenFixtures.epoch(addedAt),
            isEstimate: expiryIsEstimate ?? false
        )
    }
}

/// The kit's fixtures in the Data test bundle: byte copies of
/// `03-ENGINEERING/fixtures/`, kept in sync by `tools/sync_fixtures.sh`.
enum KitchenFixtures {
    static func data(_ name: String) throws -> Data {
        guard let url = Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Fixtures") else {
            throw FixtureError.missing(name)
        }
        return try Data(contentsOf: url)
    }

    /// `c1.json`, decoded and checked.
    static func content() throws -> ContentBundle {
        try ContentBundle.decode(try data("c1"))
    }

    /// Every kitchen of `kitchens.json` by name.
    static func kitchens() throws -> [String: [KitchenFixture]] {
        try JSONDecoder().decode(KitchensFile.self, from: try data("kitchens")).kitchens
    }

    static func decimal(_ text: String) throws -> Decimal {
        guard let value = DecimalSupport.parseDecimal(text) else { throw FixtureError.bad("decimal \(text)") }
        return value
    }

    /// The day of a `YYYY-MM-DD` text.
    static func day(_ text: String) throws -> CalendarDay {
        guard let day = CalendarDay(iso: text) else { throw FixtureError.bad("day \(text)") }
        return day
    }

    /// The day of a UTC instant text such as `2026-04-10T08:01:00Z`, or the
    /// midnight of a date-only text; any other shape is an error, never a
    /// guessed midnight.
    static func epoch(_ text: String) throws -> Int {
        let day = try day(String(text.prefix(10)))
        let scalars = Array(text.unicodeScalars)
        guard scalars.count != 10 else { return day.dayNumber * 86_400 }
        guard scalars.count == 20, scalars[10] == "T", scalars[13] == ":",
              scalars[16] == ":", scalars[19] == "Z"
        else { throw FixtureError.bad("instant \(text)") }
        func two(_ index: Int) throws -> Int {
            let high = scalars[index]
            let low = scalars[index + 1]
            guard ("0"..."9").contains(high), ("0"..."9").contains(low) else {
                throw FixtureError.bad("instant \(text)")
            }
            return Int(high.value - 48) * 10 + Int(low.value - 48)
        }
        let seconds = try two(11) * 3600 + two(14) * 60 + two(17)
        return day.dayNumber * 86_400 + seconds
    }

    private struct KitchensFile: Decodable {
        let kitchens: [String: [KitchenFixture]]
        let today: String
    }
}

/// A fixture that the test bundle does not hold, or a value of the wrong shape.
enum FixtureError: Error {
    case missing(String)
    case bad(String)
}
