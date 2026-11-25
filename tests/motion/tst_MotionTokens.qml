import QtQuick
import QtTest
import "../../core/motion"

TestCase {
    id: test
    name: "MotionTokens"

    MotionTokens { id: motion }

    function init() {
        motion.animationsEnabled = true
        motion.suppressAnimations = false
        motion.speedScale = 1.0
        motion.durationFastMs = 120
        motion.durationNormalMs = 220
        motion.durationMorphMs = 280
        motion.easingSnappyName = "OutCubic"
    }

    function test_defaults() {
        compare(motion.durationFast, 120)
        compare(motion.durationNormal, 220)
        compare(motion.durationMorph, 280)
    }

    function test_disabledAndSpeed() {
        motion.animationsEnabled = false
        compare(motion.durationFast, 0)
        motion.animationsEnabled = true
        motion.speedScale = 2.0
        compare(motion.durationFast, 60)
    }

    function test_configurableCurve() {
        compare(motion.easingSnappy, Easing.OutCubic)
        motion.easingSnappyName = "Linear"
        compare(motion.easingSnappy, Easing.Linear)
    }
}
