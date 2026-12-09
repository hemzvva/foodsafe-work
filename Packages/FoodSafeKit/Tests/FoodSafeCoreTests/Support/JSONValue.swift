import Foundation

/// One JSON value, decoded without coercing one case into another: a JSON
/// `true` or `1.5` is never read as an `Int` (TESTING §3.1).
enum JSONValue: Codable, Equatable, Sendable {
    case null
    case bool(Bool)
    case int(Int)
    case double(Double)
    case string(String)
    case array([JSONValue])
    case object([String: JSONValue])

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let value = try? container.decode(Bool.self) {
            self = .bool(value)
        } else if let value = try? container.decode(Int.self) {
            self = .int(value)
        } else if let value = try? container.decode(Double.self) {
            self = .double(value)
        } else if let value = try? container.decode(String.self) {
            self = .string(value)
        } else if let value = try? container.decode([JSONValue].self) {
            self = .array(value)
        } else if let value = try? container.decode([String: JSONValue].self) {
            self = .object(value)
        } else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "not a JSON value"))
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .null: try container.encodeNil()
        case .bool(let value): try container.encode(value)
        case .int(let value): try container.encode(value)
        case .double(let value): try container.encode(value)
        case .string(let value): try container.encode(value)
        case .array(let value): try container.encode(value)
        case .object(let value): try container.encode(value)
        }
    }

    var isNull: Bool {
        self == .null
    }

    func int() throws -> Int {
        guard case .int(let value) = self else { throw JSONAccessError.wrongValue }
        return value
    }

    func double() throws -> Double {
        guard case .double(let value) = self else { throw JSONAccessError.wrongValue }
        return value
    }

    func string() throws -> String {
        guard case .string(let value) = self else { throw JSONAccessError.wrongValue }
        return value
    }

    func bool() throws -> Bool {
        guard case .bool(let value) = self else { throw JSONAccessError.wrongValue }
        return value
    }

    func array() throws -> [JSONValue] {
        guard case .array(let value) = self else { throw JSONAccessError.wrongValue }
        return value
    }

    func object() throws -> [String: JSONValue] {
        guard case .object(let value) = self else { throw JSONAccessError.wrongValue }
        return value
    }

    subscript(_ key: String) -> JSONValue? {
        get {
            guard case .object(let value) = self else { return nil }
            return value[key]
        }
        set {
            guard case .object(var value) = self else { return }
            value[key] = newValue
            self = .object(value)
        }
    }

    subscript(_ index: Int) -> JSONValue? {
        get {
            guard case .array(let value) = self, value.indices.contains(index) else { return nil }
            return value[index]
        }
        set {
            guard case .array(var value) = self, value.indices.contains(index) else { return }
            value[index] = newValue ?? .null
            self = .array(value)
        }
    }
}

/// A value of the wrong JSON case, read by a strict accessor.
enum JSONAccessError: Error {
    case wrongValue
}
