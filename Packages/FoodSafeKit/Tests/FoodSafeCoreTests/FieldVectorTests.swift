import Foundation
import Testing
@testable import FoodSafeCore

/// B-25 and B-26 against the vectors.
@Suite("B-25, B-26 report and log")
struct FieldVectorTests {
    @Test("B-25 problem report", arguments: try Fixtures.vectors(of: "B-25"))
    func b25(_ vector: Vector) throws {
        switch try vector.string("kind") {
        case "fact":
            let want = try vector.expected.string()
            let raw = try vector.optionalText("raw")
            #expect(ProblemReport.factText(raw) == want, "\(vector.label)")
        case "note":
            let want = try vector.expected.string()
            let raw = try vector.optionalText("raw")
            #expect(ProblemReport.noteText(raw) == want, "\(vector.label)")
        case "attachment":
            let sizes = try vector.array("sizes").map { try $0.int() }
            let plan = ProblemReport.attachmentPlan(sizes: sizes, limit: try vector.int("limit"))
            let stateText = try vector.expected.required("state").string()
            let state = try #require(AttachmentState(rawValue: stateText))
            let want = AttachmentPlan(
                state: state,
                files: try vector.expected.required("files").int(),
                bytes: try vector.expected.required("bytes").int()
            )
            #expect(plan == want, "\(vector.label)")
        case "limits":
            let expected = vector.expected
            let attachmentMaxBytes = try expected.required("attachmentMaxBytes").int()
            let channels = try expected.required("channels").array().map { try $0.string() }
            let eventLines = try expected.required("eventLines").int()
            let factMax = try expected.required("factMax").int()
            let firstLine = try expected.required("firstLine").string()
            let noteMax = try expected.required("noteMax").int()
            let permissionWords = try expected.required("permissionWords").array().map { try $0.string() }
            #expect(Policy.reportAttachmentMaxBytes == attachmentMaxBytes, "\(vector.label)")
            #expect(ReportChannel.allCases.map(\.rawValue) == channels, "\(vector.label)")
            #expect(Policy.reportEventLines == eventLines, "\(vector.label)")
            #expect(Policy.reportFactMax == factMax, "\(vector.label)")
            #expect(ProblemReport.firstLine == firstLine, "\(vector.label)")
            #expect(Policy.reportNoteMax == noteMax, "\(vector.label)")
            #expect(PermissionState.allCases.map(\.rawValue) == permissionWords, "\(vector.label)")
        case "report":
            let record = try Fixtures.reportRecord(try vector.value("report"))
            let want = try vector.expected.required("text").string()
            #expect(ProblemReport.build(record) == want, "\(vector.label)")
        default:
            Issue.record("unknown kind \(vector.label)")
        }
    }

    @Test("B-26 event log", arguments: try Fixtures.vectors(of: "B-26"))
    func b26(_ vector: Vector) throws {
        switch try vector.string("kind") {
        case "utc":
            let want = try vector.expected.string()
            let epoch = try vector.int("epoch")
            #expect(EventLog.utcText(epoch: epoch) == want, "\(vector.label)")
        case "detail":
            let want = try vector.expected.string()
            let raw = try vector.string("raw")
            #expect(EventLog.detailText(raw) == want, "\(vector.label)")
        case "eventLine":
            let codeText = try vector.string("code")
            let got: String?
            if let code = EventCode(rawValue: codeText) {
                got = EventLog.line(
                    epoch: try vector.int("epoch"),
                    code: code,
                    detail: try vector.string("detail")
                )
            } else {
                got = nil
            }
            if vector.expected.isNull {
                #expect(got == nil, "\(vector.label)")
            } else {
                let want = try vector.expected.string()
                #expect(got == want, "\(vector.label)")
            }
        case "eventCodes":
            let want = try vector.expectedTexts()
            #expect(EventCode.allCases.map(\.rawValue) == want, "\(vector.label)")
        case "logKeep":
            let lines = try vector.array("lines").map { try $0.string() }
            let got = EventLog.keep(lines, newest: try vector.int("max"))
            let want = try vector.expectedTexts()
            #expect(got == want, "\(vector.label)")
        case "limits":
            let detailMax = try vector.expected.required("detailMax").int()
            let logMaxLines = try vector.expected.required("logMaxLines").int()
            #expect(Policy.eventDetailMax == detailMax, "\(vector.label)")
            #expect(Policy.logMaxLines == logMaxLines, "\(vector.label)")
        default:
            Issue.record("unknown kind \(vector.label)")
        }
    }
}
