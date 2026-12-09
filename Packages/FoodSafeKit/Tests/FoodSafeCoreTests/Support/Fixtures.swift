import Foundation
@testable import FoodSafeCore

/// The kit's fixture files, read from the test bundle (they are byte copies of
/// `03-ENGINEERING/fixtures/`, kept in sync by `tools/sync_fixtures.sh`).
enum Fixtures {
    /// The fixed test date of BUSINESS-RULES.md.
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
}

/// A fixture that the test bundle does not hold.
enum FixtureError: Error {
    case missing(String)
}
