import Foundation
@testable import FoodSafeCore

/// The kit's fixture files, read from the test bundle (they are byte copies of
/// `03-ENGINEERING/fixtures/`, kept in sync by `tools/sync_fixtures.sh`).
enum Fixtures {
    /// The fixed test date of BUSINESS-RULES.md (2026-04-18).
    static var today: CalendarDay {
        CalendarDay(dayNumber: 20561)
    }

    static func data(_ name: String) throws -> Data {
        guard let url = Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Fixtures") else {
            throw FixtureError.missing(name)
        }
        return try Data(contentsOf: url)
    }

    static func json(_ name: String) throws -> JSONValue {
        try JSONDecoder().decode(JSONValue.self, from: try data(name))
    }

    /// The catalog content of `c1.json`, decoded and checked.
    static func content() throws -> ContentBundle {
        try ContentBundle.decode(try data("c1"))
    }

    /// The content of the vector when it has one, else `c1.json`; an inline
    /// content is parsed, not checked (TESTING §3.2).
    static func content(of vector: Vector) throws -> ContentBundle {
        guard let inline = vector.input["content"] else { return try content() }
        return try ContentBundle.parse(try JSONEncoder().encode(inline))
    }

    /// One vector rule's cases, in the order of the file.
    static func vectors(of rule: String) throws -> [Vector] {
        let file = try JSONDecoder().decode(VectorFile.self, from: try data("rules-vectors"))
        guard let cases = file.rules[rule] else { throw FixtureError.missing(rule) }
        return cases.map { Vector(rule: rule, name: $0.name, input: $0.input, expected: $0.expected) }
    }

    /// The row of a kitchen of `kitchens.json`, with the name resolved from the content.
    /// `EMPTY` is the vectors' empty kitchen and has no rows in the file.
    static func kitchen(_ name: String, content: ContentBundle) throws -> [Row] {
        if name == "EMPTY" { return [] }
        let file = try JSONDecoder().decode(KitchensFile.self, from: try data("kitchens"))
        guard let rows = file.kitchens[name] else { throw FixtureError.missing(name) }
        return try rows.map { try row($0, content: content) }
    }

    /// Rows written inline in a vector.
    static func rows(_ values: [JSONValue], content: ContentBundle) throws -> [Row] {
        try values.map { try row($0, content: content) }
    }

    /// A recipe line written inline in a vector.
    static func recipeLine(_ value: JSONValue) throws -> RecipeLine {
        RecipeLine(
            ingredientId: try value.required("ingredientId").string(),
            amount: try value.required("amount").decimalText(),
            unit: try value.required("unit").unit(),
            isOptional: try value["isOptional"]?.bool() ?? false
        )
    }

    /// The recipe that a B-16 vector builds from its lines (TESTING §3.2).
    static func recipe(lines: [RecipeLine], baseServings: Int) -> Recipe {
        Recipe(
            id: "vector",
            title: "Vector",
            heroArtId: "recipe.vector",
            totalMinutes: 1,
            baseServings: baseServings,
            lines: lines,
            steps: [RecipeStep(
                title: "Step",
                instruction: "Step",
                pictureId: "step.vector",
                ingredientIds: [],
                timerSeconds: nil
            )]
        )
    }

    /// The record of a B-25 `report` vector (TESTING §3.3): a word outside a
    /// list is nil, and a boolean or a fraction where an integer belongs is nil.
    static func reportRecord(_ value: JSONValue) throws -> ReportRecord {
        var record = ReportRecord()
        record.appVersion = try value.optionalText("appVersion")
        record.build = try value.optionalText("build")
        record.channel = try word(value, "channel", as: ReportChannel.self)
        record.deviceModel = try value.optionalText("deviceModel")
        record.osVersion = try value.optionalText("osVersion")
        record.osBuild = try value.optionalText("osBuild")
        record.calendar = try value.optionalText("calendar")
        record.tzOffsetMinutes = integer(value, "tzOffsetMinutes")
        record.notifications = try word(value, "notifications", as: PermissionState.self)
        record.alarms = try word(value, "alarms", as: PermissionState.self)
        record.reminderMinute = integer(value, "reminderMinute")
        record.textSize = try value.optionalText("textSize")
        record.reduceMotion = boolean(value, "reduceMotion")
        record.lowPower = boolean(value, "lowPower")
        record.freeMB = integer(value, "freeMB")
        record.items = integer(value, "items")
        if let list = try value["diagnosticSizes"]?.array() {
            record.diagnosticSizes = try list.map { try $0.int() }
        }
        if let list = try value["eventLines"]?.array() {
            record.eventLines = try list.map { try $0.string() }
        }
        record.note = try value.optionalText("note")
        return record
    }

    private static func word<T: RawRepresentable>(
        _ value: JSONValue,
        _ key: String,
        as type: T.Type
    ) throws -> T? where T.RawValue == String {
        guard let text = try value.optionalText(key) else { return nil }
        return T(rawValue: text)
    }

    private static func integer(_ value: JSONValue, _ key: String) -> Int? {
        guard let raw = value[key], case .int(let number) = raw else { return nil }
        return number
    }

    private static func boolean(_ value: JSONValue, _ key: String) -> Bool? {
        guard let raw = value[key], case .bool(let flag) = raw else { return nil }
        return flag
    }

    static func row(_ value: JSONValue, content: ContentBundle) throws -> Row {
        let ingredientId = try value.optionalText("ingredientId")
        let customName = try value.optionalText("customName")
        let name = ingredientId.flatMap { content.ingredient($0)?.name } ?? customName ?? ""
        return Row(
            id: try value.required("id").string(),
            ingredientId: ingredientId,
            name: name,
            quantity: try value.required("quantity").decimalText(),
            startingQuantity: try value.required("startingQuantity").decimalText(),
            unit: try value.required("unit").unit(),
            zone: try value.required("zone").zone(),
            expiry: try value.required("expiryDate").day(),
            addedAt: try value.required("addedAt").epoch(),
            isEstimate: try value["expiryIsEstimate"]?.bool() ?? false
        )
    }

    /// The day of a `YYYY-MM-DD` text.
    static func day(_ text: String) throws -> CalendarDay {
        guard let day = CalendarDay(iso: text) else { throw FixtureError.bad("day \(text)") }
        return day
    }

    /// The day of a UTC instant text such as `2026-04-10T08:01:00Z` (or a
    /// date-time without zone, whose first ten characters are the day).
    static func epoch(_ text: String) throws -> Int {
        let day = try day(String(text.prefix(10)))
        let scalars = Array(text.unicodeScalars)
        guard scalars.count >= 19, scalars[10] == "T", scalars[13] == ":", scalars[16] == ":"
        else { return day.dayNumber * 86400 }
        func two(_ index: Int) throws -> Int {
            let high = scalars[index]
            let low = scalars[index + 1]
            guard ("0"..."9").contains(high), ("0"..."9").contains(low) else {
                throw FixtureError.bad("instant \(text)")
            }
            return Int(high.value - 48) * 10 + Int(low.value - 48)
        }
        let seconds = try two(11) * 3600 + two(14) * 60 + two(17)
        return day.dayNumber * 86400 + seconds
    }

    // MARK: - The file shapes

    private struct VectorFile: Decodable {
        let schema: Int
        let rules: [String: [RawVector]]
    }

    private struct RawVector: Decodable {
        let name: String
        let input: JSONValue
        let expected: JSONValue
    }

    private struct KitchensFile: Decodable {
        let kitchens: [String: [JSONValue]]
        let today: String
    }
}

/// A fixture that the test bundle does not hold, or a value of the wrong shape.
enum FixtureError: Error {
    case missing(String)
    case bad(String)
}
