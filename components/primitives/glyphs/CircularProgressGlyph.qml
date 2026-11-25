pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Common

Item {
    id: indicator

    property string progressState: "idle"          // "idle" | "charging" | "completed"
    property real progress: 0.0            // 0.0 .. 1.0
    property var styleTokens: null
    property var motionTokens: null
    property var iconsPadManager: null
    property string action: ""
    property url centerIcon: ""
    property real centerIconSize: 18
    property bool circularImage: false
    property color centerIconTintColor: "transparent"
    property real ringSize: 34

    readonly property real clampedProgress: {
        if (progressState === "completed")
            return 1.0
        if (progressState === "idle")
            return 0.0
        return Math.max(0.0, Math.min(1.0, progress))
    }

    property real animatedProgress: clampedProgress
    readonly property int animDuration: motionTokens ? motionTokens.durationFast : 120
    readonly property int animEasing: motionTokens ? motionTokens.easingSnappy : Easing.OutCubic
    readonly property color ringColor: styleTokens ? styleTokens.accentColor : Theme.primary
    readonly property color trackColor: styleTokens
        ? Qt.alpha(styleTokens.m3OutlineVariant ?? styleTokens.onSurfaceColor("chrome"), 0.35)
        : (Theme.outlineVariant ? Qt.alpha(Theme.outlineVariant, 0.35) : Qt.rgba(1, 1, 1, 0.20))

    Behavior on animatedProgress {
        NumberAnimation {
            duration: indicator.animDuration
            easing.type: indicator.animEasing
        }
    }

    onAnimatedProgressChanged: ringCanvas.requestPaint()
    onProgressStateChanged: ringCanvas.requestPaint()
    onRingColorChanged: ringCanvas.requestPaint()
    onTrackColorChanged: ringCanvas.requestPaint()

    implicitWidth: ringSize
    implicitHeight: ringSize

    Canvas {
        id: ringCanvas
        anchors.fill: parent
        antialiasing: true

        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            const cx = width / 2
            const cy = height / 2
            const r = Math.min(cx, cy) - 2.5

            // Track base
            ctx.beginPath()
            ctx.arc(cx, cy, r, 0, Math.PI * 2)
            ctx.lineWidth = 2.5
            ctx.strokeStyle = indicator.trackColor
            ctx.stroke()

            // Arco de progreso
            if (indicator.animatedProgress > 0.005) {
                const start = -Math.PI / 2
                const end = start + Math.PI * 2 * indicator.animatedProgress
                ctx.beginPath()
                ctx.arc(cx, cy, r, start, end)
                ctx.lineWidth = 2.8
                ctx.lineCap = "round"
                ctx.strokeStyle = indicator.ringColor
                ctx.stroke()
            }
        }
    }

    Item {
        id: centerImageMask
        anchors.centerIn: parent
        width: indicator.centerIconSize
        height: indicator.centerIconSize
        visible: false
        layer.enabled: indicator.circularImage

        Rectangle {
            anchors.fill: parent
            radius: width / 2
        }
    }

    Item {
        id: centerImageLayer
        anchors.centerIn: parent
        width: indicator.centerIconSize
        height: indicator.centerIconSize
        visible: indicator.centerIcon.toString() !== "" && centerImage.status === Image.Ready

        layer.enabled: indicator.circularImage || indicator.centerIconTintColor.a > 0
        layer.effect: MultiEffect {
            colorization: indicator.centerIconTintColor.a > 0 ? 1.0 : 0.0
            colorizationColor: indicator.centerIconTintColor
            maskEnabled: indicator.circularImage
            maskSource: centerImageMask
        }

        Image {
            id: centerImage
            anchors.fill: parent
            sourceSize.width: indicator.centerIconSize
            sourceSize.height: indicator.centerIconSize
            source: indicator.centerIcon
            fillMode: indicator.circularImage ? Image.PreserveAspectCrop : Image.PreserveAspectFit
            smooth: true
        }
    }

    InputGlyph {
        anchors.centerIn: parent
        visible: indicator.action !== "" && (indicator.centerIcon.toString() === "" || centerImage.status !== Image.Ready)
        iconsPadManager: indicator.iconsPadManager
        styleTokens: indicator.styleTokens
        action: indicator.action
    }
}
