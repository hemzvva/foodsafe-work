import FoodSafeCore
import SwiftUI

/// The first part of S-19 that S-18 leads to: the title and the complete report
/// text, built by Core's `ProblemReport.build` and selectable, never editable
/// (SURFACE-SPECS S-19, R-19-7).
///
/// T-17 fills the rest of S-19 (the note, the send and copy controls, the
/// result lines). This view shows the report that a launch failure produces.
public struct ReportProblemView: View {
    private let record: ReportRecord
    private let reportText: String

    public init(record: ReportRecord) {
        self.record = record
        reportText = ProblemReport.build(record)
    }

    public var body: some View {
        ZStack {
            FSPaperBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: FSSpace.Rhythm.five) {
                    FSTiltText(Copy.s19.title, .screenTitle, angle: FSTilt.screenTitle(5))
                        .fsIdentifier(FSID.S19.title)
                        .accessibilityAddTraits(.isHeader)
                    FSText(Copy.s19.intro, .body, tint: FSPalette.inkSoft)
                        .fsIdentifier(FSID.S19.intro)
                    Text(verbatim: reportText)
                        .font(FSTextRole.metadata.font())
                        .foregroundStyle(FSPalette.ink.color)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(FSSpace.Rhythm.four)
                        .background {
                            RoundedRectangle(cornerRadius: FSRadius.card, style: .continuous)
                                .fill(FSPalette.card.color)
                        }
                        .overlay {
                            RoundedRectangle(cornerRadius: FSRadius.card, style: .continuous)
                                .strokeBorder(FSPalette.lineSoft.color, lineWidth: FSStroke.card)
                        }
                        .fsIdentifier(FSID.S19.reportText)
                }
                .padding(FSSpace.inset)
            }
        }
    }
}
