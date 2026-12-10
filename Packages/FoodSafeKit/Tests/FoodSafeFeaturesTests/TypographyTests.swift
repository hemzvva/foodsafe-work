import Foundation
import Testing
import FoodSafeFeatures

@Suite("TYPOGRAPHY roles")
struct TypographyTests {
    private struct Row {
        let role: FSTextRole
        let face: FSFace
        let size: Int
        let style: String
    }

    private func rows() throws -> [Row] {
        let text = try KitFiles.text("02-DESIGN/TYPOGRAPHY.md")
        let table = try #require(KitMarkdown.tables(in: text, under: "## 3.").first)
        let faces: [String: FSFace] = [
            "Patrick Hand": .patrickHand,
            "Caveat Brush": .caveatBrush,
            "Kalam Bold": .kalamBold,
            "Kalam Regular": .kalamRegular,
            "Kalam Light": .kalamLight,
        ]
        return try table.rows.map { cells in
            let name = try #require(cells.first)
            let role = try #require(FSTextRole(rawValue: name), "\(name)")
            let faceName = try #require(cells.element(1))
            let face = try #require(faces[faceName], "\(faceName)")
            let sizeText = try #require(cells.element(2))
            let size = try #require(Int(sizeText), "\(sizeText)")
            let style = (cells.element(3) ?? "").trimmingCharacters(in: CharacterSet(charactersIn: "."))
            return Row(role: role, face: face, size: size, style: style)
        }
    }

    @Test("TYPOGRAPHY §3 the 21 roles equal the table")
    func roleTable() throws {
        let rows = try rows()
        #expect(rows.count == 21)
        #expect(FSTextRole.allCases.count == 21)
        #expect(Set(rows.map(\.role)) == Set(FSTextRole.allCases))
        for row in rows {
            #expect(row.role.face == row.face, "\(row.role)")
            #expect(Int(row.role.size) == row.size, "\(row.role)")
            #expect(String(describing: row.role.style) == row.style, "\(row.role)")
        }
    }

    @Test("TYPOGRAPHY §4 no role is under 14 except tabLabel, and Kalam Light is at least 20")
    func sizeFloors() throws {
        for row in try rows() {
            if row.role == .tabLabel {
                #expect(row.size == 12)
            } else {
                #expect(row.size >= 14, "\(row.role)")
            }
            if row.face == .kalamLight {
                #expect(row.size >= 20, "\(row.role)")
            }
        }
    }

    @Test("TYPOGRAPHY §6 the caps and the floor of the roles")
    func caps() {
        #expect(FSTextRole.label.limit == .capped(.xxxLarge))
        #expect(FSTextRole.badge.limit == .capped(.xxxLarge))
        #expect(FSTextRole.tabLabel.limit == .capped(.xxxLarge))
        #expect(FSTextRole.timerDigits.limit == .capped(.accessibility2))
        #expect(FSTextRole.note.limit == .floor(.large))
        #expect(FSTextRole.tagline.limit == .floor(.large))
        #expect(FSTextRole.body.limit == .none)
    }

    @Test("TYPOGRAPHY §5 the digit cell is at least the widest digit and the colon at least the colon")
    func digitCells() {
        for size: CGFloat in [12, 18, 28, 64, 100] {
            #expect(FSDigitCell.digitWidthFactor * size >= FSDigitCell.widestDigitAdvance * size)
            #expect(FSDigitCell.colonWidthFactor * size >= FSDigitCell.colonAdvance * size)
            #expect(FSDigitCell.width(of: "1", pointSize: size) == FSDigitCell.digitWidthFactor * size)
            #expect(FSDigitCell.width(of: ":", pointSize: size) == FSDigitCell.colonWidthFactor * size)
        }
    }

    @Test("TYPOGRAPHY §6 the Bold Text mapping of each face")
    func legibility() {
        #expect(FSLegibility.face(.kalamLight, boldText: true) == .kalamRegular)
        #expect(FSLegibility.face(.kalamRegular, boldText: true) == .kalamBold)
        #expect(FSLegibility.face(.kalamBold, boldText: true) == .kalamBold)
        #expect(FSLegibility.face(.patrickHand, boldText: true) == .patrickHand)
        #expect(FSLegibility.face(.caveatBrush, boldText: true) == .caveatBrush)
        for face in FSFace.allCases {
            #expect(FSLegibility.face(face, boldText: false) == face)
        }
        #expect(FSLegibility.text(FSPalette.inkSoft, face: .patrickHand, boldText: true) == FSPalette.ink)
        #expect(FSLegibility.text(FSPalette.inkSoft, face: .kalamBold, boldText: true) == FSPalette.inkSoft)
    }

    @Test("TYPOGRAPHY §1 the five PostScript names are the manifest's")
    func postScriptNames() throws {
        let data = try KitFiles.data("assets/fonts/fonts-manifest.json")
        let root = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        let fonts = try #require(root["fonts"] as? [[String: Any]])
        let names = Set(fonts.compactMap { $0["postscript_name"] as? String })
        #expect(names == Set(FSFace.allCases.map(\.rawValue)))
    }
}
