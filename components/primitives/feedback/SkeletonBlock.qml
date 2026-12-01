import QtQuick
import qs.Common

// Neutral placeholder that keeps the final geometry while content loads.
// Deliberately rectangular: mask effects are reserved for real surfaces.
Rectangle {
    id: skeleton

    property var styleTokens: null
    property var motionTokens: null
    property bool active: true
    property real cornerRadius: Theme.cornerRadius
    property bool circle: false

    readonly property bool animated: active
        && (motionTokens ? motionTokens.animationsEnabled : true)

    color: styleTokens ? styleTokens.m3SurfaceContainer : Theme.surfaceContainer
    radius: circle ? height / 2 : skeleton.cornerRadius
    Accessible.ignored: true

    SequentialAnimation on opacity {
        running: skeleton.animated
        loops: Animation.Infinite
        NumberAnimation {
            to: 0.55
            duration: skeleton.motionTokens ? skeleton.motionTokens.durationNormal : 220
            easing.type: skeleton.motionTokens ? skeleton.motionTokens.easingSmooth : Easing.InOutCubic
        }
        NumberAnimation {
            to: 0.95
            duration: skeleton.motionTokens ? skeleton.motionTokens.durationNormal : 220
            easing.type: skeleton.motionTokens ? skeleton.motionTokens.easingSmooth : Easing.InOutCubic
        }
    }
}
