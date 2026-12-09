import Foundation
import Testing
@testable import FoodSafeCore

/// B-22 against the vectors.
@Suite("B-22 timers and the alarm plan")
struct TimerVectorTests {
    @Test("B-22 timers", arguments: try Fixtures.vectors(of: "B-22"))
    func b22(_ vector: Vector) throws {
        switch try vector.string("kind") {
        case "reading":
            var timer = Timers.start(
                now: try vector.value("startedAt").number(),
                seconds: try vector.int("durationSeconds")
            )
            for _ in 0..<(try vector.int("plusMinutes")) {
                timer = Timers.plusMinute(timer)
            }
            let now = try vector.value("now").number()
            let remaining = try vector.expected.required("remaining").number()
            let label = try vector.expected.required("label").string()
            let fill = try vector.expected.required("fill").number()
            #expect(Timers.remaining(timer, now: now) == remaining, "\(vector.label) remaining")
            #expect(Timers.label(timer, now: now) == label, "\(vector.label) label")
            #expect(abs(Timers.fill(timer, now: now) - fill) <= 0.000000001, "\(vector.label) fill")
        case "idle":
            let want = try vector.expected.string()
            let seconds = try vector.int("seconds")
            #expect(Timers.idleText(seconds: seconds) == want, "\(vector.label)")
        case "discard":
            var ends: [Double] = []
            if let value = vector.input["timerEndsAt"], !value.isNull {
                ends = [try value.number()]
            }
            let got = Timers.isSessionDiscarded(
                now: try vector.value("now").number(),
                lastTouchedAt: try vector.value("lastTouchedAt").number(),
                timerEnds: ends
            )
            let want = try vector.expected.bool()
            #expect(got == want, "\(vector.label)")
        case "alarmTitle":
            let got = Timers.alarmTitle(
                stepTitle: try vector.string("stepTitle"),
                recipeTitle: try vector.string("recipeTitle")
            )
            let want = try vector.expected.string()
            #expect(got == want, "\(vector.label)")
        case "alarmPlan":
            let timers = try vector.array("timers").map { value in
                PlannedTimer(
                    stepPosition: try value.required("stepPosition").int(),
                    endsAt: try value.required("endsAt").number(),
                    alarmId: try value.optionalText("alarmId"),
                    title: try value.required("title").string()
                )
            }
            let system = try vector.array("system").map { value in
                SystemAlarm(
                    id: try value.required("id").string(),
                    fireDate: try value.optionalNumber("fireDate")
                )
            }
            let authorization = try vector.value("authorization").permissionState()
            let got = AlarmPlanner.plan(
                timers: timers,
                now: try vector.value("now").number(),
                system: system,
                authorization: authorization
            )
            let want = try vector.expected.array().map { value -> AlarmCall in
                switch try value.required("op").string() {
                case "requestAuthorization":
                    return .requestAuthorization
                case "cancel":
                    return .cancel(id: try value.required("id").string())
                case "forget":
                    return .forget(stepPosition: try value.required("stepPosition").int())
                case "schedule":
                    return .schedule(
                        stepPosition: try value.required("stepPosition").int(),
                        fireDate: try value.required("fireDate").number(),
                        title: try value.required("title").string()
                    )
                default:
                    throw FixtureError.bad("op \(vector.label)")
                }
            }
            #expect(got == want, "\(vector.label)")
        default:
            Issue.record("unknown kind \(vector.label)")
        }
    }
}
