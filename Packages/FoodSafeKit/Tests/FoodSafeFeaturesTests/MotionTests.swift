import Testing
import FoodSafeFeatures

@Suite("MOTION tokens")
struct MotionTests {
    @Test("MOTION §2 the tokens carry the documented values")
    func values() {
        #expect(FSMotionToken.quick.duration == 0.18)
        #expect(FSMotionToken.standard.duration == 0.32)
        #expect(FSMotionToken.slow.duration == 0.5)
        #expect(FSMotionToken.spring.curve == .spring(response: 0.4, dampingFraction: 0.82))
        #expect(FSMotionToken.fade.duration == 0.15)
        #expect(FSMotionToken.fade.curve == .linear)
        #expect(FSMotionToken.quick.curve == .easeOut)
        #expect(FSMotionToken.standard.curve == .easeInOut)
    }

    @Test("MOTION §6 with Reduce Motion on every token resolves to a fade or to none")
    func reduceMotion() {
        for token in FSMotionToken.allCases {
            let resolved = FSMotion.resolve(token, reduceMotion: true)
            #expect(resolved.token == .fade || resolved.token == .none, "\(token)")
        }
        #expect(FSMotion.resolve(.standard, reduceMotion: true).token == .fade)
        #expect(FSMotion.resolve(.standard, reduceMotion: true).duration == FSMotionToken.fade.duration)
        #expect(FSMotion.resolve(.none, reduceMotion: true).token == .none)
        #expect(FSMotion.resolve(.none, reduceMotion: true).animation == nil)
    }

    @Test("MOTION without Reduce Motion every token keeps itself")
    func withoutReduceMotion() {
        for token in FSMotionToken.allCases {
            let resolved = FSMotion.resolve(token, reduceMotion: false)
            #expect(resolved.token == token)
            #expect(resolved.duration == token.duration)
            #expect(resolved.curve == token.curve)
        }
    }
}
