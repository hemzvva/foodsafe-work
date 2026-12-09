import Foundation
@testable import FoodSafeCore

/// One case of `rules-vectors.json`, with the strict readers that the rule tests use.
struct Vector: Sendable {
    let rule: String
    let name: String
    let input: JSONValue
    let expected: JSONValue

    var label: String { "\(rule) \(name)" }

    func value(_ key: String) throws -> JSONValue { try input.required(key) }
    func string(_ key: String) throws -> String { try value(key).string() }
    func int(_ key: String) throws -> Int { try value(key).int() }
    func bool(_ key: String) throws -> Bool { try value(key).bool() }
    func day(_ key: String) throws -> CalendarDay { try value(key).day() }
    func decimal(_ key: String) throws -> Decimal { try value(key).decimalText() }
    func unit(_ key: String) throws -> MeasureUnit { try value(key).unit() }
    func array(_ key: String) throws -> [JSONValue] { try value(key).array() }
    func object(_ key: String) throws -> [String: JSONValue] { try value(key).object() }
    func optionalText(_ key: String) throws -> String? { try input.optionalText(key) }
    func optionalUnit(_ key: String) throws -> MeasureUnit? { try input.optionalUnit(key) }
    func optionalZone(_ key: String) throws -> StorageZone? { try input.optionalZone(key) }

    /// The expected list of texts.
    func expectedTexts() throws -> [String] {
        try expected.array().map { try $0.string() }
    }
}

extension JSONValue {
    func required(_ key: String) throws -> JSONValue {
        guard let value = self[key] else { throw FixtureError.bad("no key \(key)") }
        return value
    }

    func optionalText(_ key: String) throws -> String? {
        guard let raw = self[key], !raw.isNull else { return nil }
        return try raw.string()
    }

    func optionalUnit(_ key: String) throws -> MeasureUnit? {
        guard let text = try optionalText(key) else { return nil }
        guard let unit = MeasureUnit(rawValue: text) else { throw FixtureError.bad("unit \(text)") }
        return unit
    }

    func optionalZone(_ key: String) throws -> StorageZone? {
        guard let text = try optionalText(key) else { return nil }
        guard let zone = StorageZone(rawValue: text) else { throw FixtureError.bad("zone \(text)") }
        return zone
    }

    /// The day of a date-time text without zone: its first ten characters.
    func dayOfInstant() throws -> CalendarDay {
        try Fixtures.day(String(try string().prefix(10)))
    }

    func decimalText() throws -> Decimal {
        let text = try string()
        guard let value = DecimalSupport.parseDecimal(text) else { throw FixtureError.bad("decimal \(text)") }
        return value
    }

    /// A JSON number as a Double: an integer is accepted where a Double is meant.
    func number() throws -> Double {
        switch self {
        case .int(let value): return Double(value)
        case .double(let value): return value
        default: throw FixtureError.bad("not a number")
        }
    }

    func optionalNumber(_ key: String) throws -> Double? {
        guard let raw = self[key], !raw.isNull else { return nil }
        return try raw.number()
    }

    func day() throws -> CalendarDay { try Fixtures.day(try string()) }

    func epoch() throws -> Int { try Fixtures.epoch(try string()) }

    func unit() throws -> MeasureUnit {
        let text = try string()
        guard let unit = MeasureUnit(rawValue: text) else { throw FixtureError.bad("unit \(text)") }
        return unit
    }

    func zone() throws -> StorageZone {
        let text = try string()
        guard let zone = StorageZone(rawValue: text) else { throw FixtureError.bad("zone \(text)") }
        return zone
    }

    func category() throws -> IngredientCategory {
        let text = try string()
        guard let category = IngredientCategory(rawValue: text) else { throw FixtureError.bad("category \(text)") }
        return category
    }

    func outcome() throws -> Outcome {
        let text = try string()
        guard let outcome = Outcome(rawValue: text) else { throw FixtureError.bad("outcome \(text)") }
        return outcome
    }

    func permissionState() throws -> PermissionState {
        let text = try string()
        guard let state = PermissionState(rawValue: text) else { throw FixtureError.bad("permission \(text)") }
        return state
    }
}

/// The text of a typed value as the vectors write it.
enum VectorText {
    static func text(_ badge: Badge?) -> JSONValue {
        badge.map { .string($0.rawValue) } ?? .null
    }

    static func text(_ state: StockState?) -> JSONValue {
        state.map { .string($0.rawValue) } ?? .null
    }

    static func text(_ tier: MatchTier?) -> JSONValue {
        tier.map { .string($0.rawValue) } ?? .null
    }

    /// The expected object of a B-08 vector: the lines, the tier, the rescue count and the status line.
    static func matchText(_ match: Match, content: ContentBundle) -> JSONValue {
        .object([
            "lines": .array(match.statuses.map { .string($0.vectorText) }),
            "tier": text(match.tier),
            "rescueCount": .int(match.rescued.count),
            "statusLine": .string(Matching.statusLine(match, content: content)),
        ])
    }
}

extension LineStatus {
    /// `have`, `swap:<id>`, `missing` or `missingOptional`, as the vectors write it.
    var vectorText: String {
        switch self {
        case .have: "have"
        case .swap(let substituteId): "swap:\(substituteId)"
        case .missing: "missing"
        case .missingOptional: "missingOptional"
        }
    }
}
