import Testing
@testable import FoodSafeCore

/// B-24 against the vectors.
@Suite("B-24 stepper")
struct StepperVectorTests {
    @Test("B-24 stepper", arguments: try Fixtures.vectors(of: "B-24"))
    func b24(_ vector: Vector) throws {
        let value = try vector.decimal("value")
        let unit = try vector.unit("unit")
        let up = try vector.expected.required("up").decimalText()
        #expect(StepperRules.up(value, unit: unit) == up, "\(vector.label)")
        let down = StepperRules.down(value, unit: unit)
        if vector.expected["down"]?.isNull ?? false {
            #expect(down == nil, "\(vector.label)")
        } else {
            let want = try vector.expected.required("down").decimalText()
            #expect(down == want, "\(vector.label)")
        }
    }
}
