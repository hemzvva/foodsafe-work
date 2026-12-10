import Foundation

/// Reads the kit documents from the repository that holds this package, so that
/// a test compares the Swift tables with the documents and not with a copy of
/// them. The root is found from the source file's path at build time.
enum KitFiles {
    static let root: URL = {
        var url = URL(fileURLWithPath: #filePath)
        for _ in 0 ..< 12 {
            url.deleteLastPathComponent()
            if FileManager.default.fileExists(atPath: url.appending(path: "02-DESIGN/tokens.json").path) {
                return url
            }
        }
        return URL(fileURLWithPath: #filePath)
    }()

    static func url(_ path: String) -> URL {
        root.appending(path: path)
    }

    static func text(_ path: String) throws -> String {
        try String(contentsOf: url(path), encoding: .utf8)
    }

    static func data(_ path: String) throws -> Data {
        try Data(contentsOf: url(path))
    }
}

/// One markdown table of a kit document.
struct KitTable {
    let rows: [[String]]

    /// The row whose first cell starts with the prefix, with every cell trimmed
    /// and without backticks.
    func row(_ prefix: String) -> [String]? {
        rows.first { $0.first?.hasPrefix(prefix) == true }
    }

    /// The first cell of every row, for a count.
    var firstCells: [String] {
        rows.compactMap(\.first)
    }
}

enum KitMarkdown {
    /// The tables under a heading that starts with the prefix, until the next
    /// heading of the same level.
    static func tables(in text: String, under headingPrefix: String) -> [KitTable] {
        var found: [KitTable] = []
        var inside = false
        var rows: [[String]] = []
        for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
            let line = String(line)
            if line.hasPrefix("## ") {
                if inside, !rows.isEmpty {
                    found.append(KitTable(rows: rows))
                    rows = []
                }
                inside = line.hasPrefix(headingPrefix)
                continue
            }
            guard inside, line.hasPrefix("|") else { continue }
            let cells = line
                .trimmingCharacters(in: .whitespaces)
                .trimmingCharacters(in: CharacterSet(charactersIn: "|"))
                .components(separatedBy: "|")
                .map { $0.trimmingCharacters(in: .whitespaces).trimmingCharacters(in: CharacterSet(charactersIn: "`")) }
            if cells.allSatisfy({ $0.allSatisfy { $0 == "-" || $0 == ":" } }) { continue }
            if let first = cells.first, first == "Token" || first == "Component" || first == "Piece"
                || first == "role" || first == "Id" || first == "face" || first == "source" {
                continue
            }
            rows.append(cells)
        }
        if inside, !rows.isEmpty {
            found.append(KitTable(rows: rows))
        }
        return found
    }

    /// Every signed decimal, and every unsigned decimal with a fraction (a
    /// tilt is written `+0.55` or `0.45`), in order. A bare integer such as the
    /// `1` of "item 1" is not a value.
    static func signedDecimals(in text: String) -> [Double] {
        var values: [Double] = []
        let characters = Array(text)
        var index = 0
        while index < characters.count {
            let character = characters[index]
            if character == "+" || character == "-" {
                var end = index + 1
                var token = String(character)
                while end < characters.count, characters[end].isNumber || characters[end] == "." {
                    token.append(characters[end])
                    end += 1
                }
                if let value = Double(token), token.contains(where: \.isNumber) {
                    values.append(value)
                    index = end
                    continue
                }
            } else if character.isNumber {
                var end = index
                var token = ""
                var hasFraction = false
                while end < characters.count, characters[end].isNumber || characters[end] == "." {
                    if characters[end] == "." { hasFraction = true }
                    token.append(characters[end])
                    end += 1
                }
                if hasFraction, let value = Double(token) {
                    values.append(value)
                }
                index = end
                continue
            }
            index += 1
        }
        return values
    }

    /// Every number in a text, integers included, in order.
    static func allNumbers(in text: String) -> [Double] {
        var values: [Double] = []
        let characters = Array(text)
        var index = 0
        while index < characters.count {
            guard characters[index].isNumber else {
                index += 1
                continue
            }
            var end = index
            var token = ""
            while end < characters.count, characters[end].isNumber || characters[end] == "." {
                token.append(characters[end])
                end += 1
            }
            if let value = Double(token) {
                values.append(value)
            }
            index = end
        }
        return values
    }

}

extension Array {
    /// The element at an index, or nil when the index is out of range. Tests
    /// never use an unchecked index.
    func element(_ index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
