import QtQuick
import Quickshell.Io

Item {
    id: motion
    visible: false

    property bool animationsEnabled: true
    property bool suppressAnimations: false
    property real speedScale: 1.0
    property int durationFastMs: 120
    property int durationNormalMs: 220
    property int durationMorphMs: 280
    property int fadeInMs: 180
    property int fadeOutMs: 140
    property int noticeMs: 2600
    property int homeCarouselMs: 350
    property int wheelWaveMs: 420
    property int wheelCloseMs: 180
    property real wheelOvershoot: 0.8
    property int sheetEntranceMs: 300
    property int marqueePauseStartMs: 700
    property int marqueePauseEndMs: 900
    property int marqueeMsPerPx: 28
    property int marqueeReturnMs: 600
    property int visualizerBarMs: 60
    property int containerTransformMs: 240
    property string containerTransformCurve: "OutCubic"
    property string easingSnappyName: "OutCubic"
    property string easingSmoothName: "InOutCubic"
    property string easingSpringName: "OutBack"
    property string fadeInEasingName: "OutCubic"
    property string fadeOutEasingName: "InCubic"
    property var containerTransform: ({})
    readonly property int containerTransformDuration: scaled(containerTransformMs)
    readonly property int containerTransformEasing: containerTransformCurve === "InOutCubic"
        ? Easing.InOutCubic : Easing.OutCubic

    function scaled(baseMs) {
        if (!animationsEnabled || suppressAnimations)
            return 0
        return Math.max(0, Math.round(baseMs / Math.max(0.1, speedScale)))
    }

    function marqueeDurationFor(overflowPx) {
        return scaled(Math.max(1200, Math.round(Math.max(0, overflowPx) * marqueeMsPerPx)))
    }

    readonly property int durationFast: scaled(durationFastMs)
    readonly property int durationNormal: scaled(durationNormalMs)
    readonly property int durationMorph: scaled(durationMorphMs)
    readonly property int homeCarouselDuration: scaled(homeCarouselMs)
    readonly property int wheelWaveDuration: scaled(wheelWaveMs)
    readonly property int wheelCloseDuration: scaled(wheelCloseMs)
    readonly property int sheetEntranceDuration: scaled(sheetEntranceMs)
    readonly property int fadeInDuration: scaled(fadeInMs)
    readonly property int fadeOutDuration: scaled(fadeOutMs)
    readonly property int marqueePauseStartDuration: scaled(marqueePauseStartMs)
    readonly property int marqueePauseEndDuration: scaled(marqueePauseEndMs)
    readonly property int marqueeReturnDuration: scaled(marqueeReturnMs)
    readonly property int visualizerBarDuration: scaled(visualizerBarMs)

    readonly property int easingSnappy: _resolveEasing(easingSnappyName, Easing.OutCubic)
    readonly property int easingSmooth: _resolveEasing(easingSmoothName, Easing.InOutCubic)
    readonly property int easingSpring: _resolveEasing(easingSpringName, Easing.OutBack)
    readonly property int fadeInEasing: _resolveEasing(fadeInEasingName, Easing.OutCubic)
    readonly property int fadeOutEasing: _resolveEasing(fadeOutEasingName, Easing.InCubic)
    readonly property int marqueeEasing: Easing.InOutSine
    readonly property int visualizerEasing: Easing.OutQuad

    function _resolveEasing(name, fallback) {
        switch (name) {
        case "Linear": return Easing.Linear
        case "InCubic": return Easing.InCubic
        case "OutCubic": return Easing.OutCubic
        case "InOutCubic": return Easing.InOutCubic
        case "OutBack": return Easing.OutBack
        case "InOutSine": return Easing.InOutSine
        case "OutQuad": return Easing.OutQuad
        default: return fallback
        }
    }

    FileView {
        id: uiConfigFile
        path: Qt.resolvedUrl("../../uiconfig.json").toString().replace("file://", "")
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const cfg = JSON.parse(text())
                motion.containerTransform = cfg.containerTransform ?? ({})
                if (cfg?.animations) {
                    if (typeof cfg.animations.containerTransformMs === "number")
                        motion.containerTransformMs = Math.max(0, cfg.animations.containerTransformMs)
                    if (typeof cfg.animations.containerTransformCurve === "string")
                        motion.containerTransformCurve = cfg.animations.containerTransformCurve
                    if (typeof cfg.animations.enabled === "boolean")
                        motion.animationsEnabled = cfg.animations.enabled
                    if (typeof cfg.animations.speed === "number")
                        motion.speedScale = cfg.animations.speed
                    if (typeof cfg.animations.durationFastMs === "number")
                        motion.durationFastMs = Math.max(0, cfg.animations.durationFastMs)
                    if (typeof cfg.animations.durationNormalMs === "number")
                        motion.durationNormalMs = Math.max(0, cfg.animations.durationNormalMs)
                    if (typeof cfg.animations.durationMorphMs === "number")
                        motion.durationMorphMs = Math.max(0, cfg.animations.durationMorphMs)
                    if (typeof cfg.animations.easingSnappy === "string")
                        motion.easingSnappyName = cfg.animations.easingSnappy
                    if (typeof cfg.animations.easingSmooth === "string")
                        motion.easingSmoothName = cfg.animations.easingSmooth
                    if (typeof cfg.animations.easingSpring === "string")
                        motion.easingSpringName = cfg.animations.easingSpring
                    if (typeof cfg.animations.fadeInEasing === "string")
                        motion.fadeInEasingName = cfg.animations.fadeInEasing
                    if (typeof cfg.animations.fadeOutEasing === "string")
                        motion.fadeOutEasingName = cfg.animations.fadeOutEasing
                    if (typeof cfg.animations.homeCarouselMs === "number")
                        motion.homeCarouselMs = Math.max(0, cfg.animations.homeCarouselMs)
                    if (typeof cfg.animations.wheelWaveMs === "number")
                        motion.wheelWaveMs = Math.max(0, cfg.animations.wheelWaveMs)
                    if (typeof cfg.animations.wheelCloseMs === "number")
                        motion.wheelCloseMs = Math.max(0, cfg.animations.wheelCloseMs)
                    if (typeof cfg.animations.wheelOvershoot === "number")
                        motion.wheelOvershoot = Math.max(0, Math.min(2, cfg.animations.wheelOvershoot))
                    if (typeof cfg.animations.sheetEntranceMs === "number")
                        motion.sheetEntranceMs = Math.max(0, cfg.animations.sheetEntranceMs)
                    if (typeof cfg.animations.fadeInMs === "number")
                        motion.fadeInMs = cfg.animations.fadeInMs
                    if (typeof cfg.animations.noticeMs === "number")
                        motion.noticeMs = Math.max(0, cfg.animations.noticeMs)
                    if (typeof cfg.animations.fadeOutMs === "number")
                        motion.fadeOutMs = cfg.animations.fadeOutMs
                    if (typeof cfg.animations.marqueePauseStartMs === "number")
                        motion.marqueePauseStartMs = Math.max(0, cfg.animations.marqueePauseStartMs)
                    if (typeof cfg.animations.marqueePauseEndMs === "number")
                        motion.marqueePauseEndMs = Math.max(0, cfg.animations.marqueePauseEndMs)
                    if (typeof cfg.animations.marqueeMsPerPx === "number")
                        motion.marqueeMsPerPx = Math.max(1, cfg.animations.marqueeMsPerPx)
                    if (typeof cfg.animations.marqueeReturnMs === "number")
                        motion.marqueeReturnMs = Math.max(0, cfg.animations.marqueeReturnMs)
                    if (typeof cfg.animations.visualizerBarMs === "number")
                        motion.visualizerBarMs = Math.max(0, cfg.animations.visualizerBarMs)
                }
            } catch (e) {
                console.warn("DuxConsole [MotionTokens]: Error en uiconfig.json ->", e)
            }
        }
    }
}
