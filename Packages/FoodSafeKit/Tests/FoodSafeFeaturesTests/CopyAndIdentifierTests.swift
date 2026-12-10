import Foundation
import Testing
import FoodSafeFeatures

@Suite("Copy and identifiers")
struct CopyAndIdentifierTests {
    @Test("Copy the shared strings of SURFACE-SPECS §2")
    func sharedStrings() throws {
        let spec = try KitFiles.text("01-PRODUCT/SURFACE-SPECS.md")
        #expect(spec.contains("`Undo`"))
        #expect(spec.contains("`Kitchen updated`"))
        #expect(spec.contains("`Copied`"))
        #expect(Copy.undo == "Undo")
        #expect(Copy.kitchenUpdated == "Kitchen updated")
        #expect(Copy.copied == "Copied")
    }

    @Test("R-00-11 every element of the surface specs has an identifier constant")
    func everyElement() throws {
        let spec = try KitFiles.text("01-PRODUCT/SURFACE-SPECS.md")
        var surface: String?
        var expected: Set<String> = []
        for line in spec.split(separator: "\n") {
            if line.hasPrefix("## S-") {
                surface = String(line.dropFirst(3).prefix(4))
                    .lowercased()
                    .replacingOccurrences(of: "-", with: "")
            }
            guard let surface, line.hasPrefix("| `") else { continue }
            let cell = line.split(separator: "|", omittingEmptySubsequences: true).first ?? ""
            let names = cell.replacingOccurrences(of: "`", with: "").split(separator: ",")
            for name in names {
                let trimmed = name.trimmingCharacters(in: .whitespaces)
                guard !trimmed.isEmpty else { continue }
                expected.insert(normalized("\(surface).\(trimmed)"))
            }
        }

        let source = try KitFiles.text(
            "Packages/FoodSafeKit/Sources/FoodSafeFeatures/Design/Identifiers/SurfaceIDs.swift"
        )
        let pattern = /FSAccessibilityID\("([^"]+)"\)/
        var actual: Set<String> = []
        for match in source.matches(of: pattern) {
            actual.insert(normalized(String(match.output.1)))
        }

        #expect(!expected.isEmpty)
        #expect(actual == expected)
    }

    @Test("R-00-11 an identifier reads sNN.element")
    func shape() {
        #expect(FSID.S02.banner.rawValue == "s02.banner")
        #expect(FSID.S06.step(2).rawValue == "s06.step-2")
        #expect(FSID.S15.row("tomato").rawValue == "s15.row-tomato")
        #expect(FSID.S01.getStarted.rawValue == "s01.get-started")
        for id in [FSID.S02.add, FSID.S13.reminderNote, FSID.S19.reportText] {
            #expect(id.rawValue.firstMatch(of: /^s[0-9]{2}\.[a-z0-9-]+$/) != nil, "\(id)")
        }
    }

    /// A placeholder, whether it is written `{category}` in the spec or
    /// `\(category)` in the Swift source, becomes one star.
    private func normalized(_ id: String) -> String {
        var result = ""
        var depth = 0
        var previousWasBackslash = false
        for character in id {
            if previousWasBackslash {
                previousWasBackslash = false
                if character == "(" {
                    depth += 1
                    result.append("*")
                    continue
                }
            }
            switch character {
            case "{":
                if depth == 0 { result.append("*") }
                depth += 1
            case "}":
                depth = max(0, depth - 1)
            case "\\" where depth == 0:
                previousWasBackslash = true
            case ")" where depth > 0:
                depth -= 1
            default:
                if depth == 0 { result.append(character) }
            }
        }
        return result
    }
}
