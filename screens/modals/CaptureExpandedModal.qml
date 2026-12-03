pragma ComponentBehavior: Bound
import QtQuick
import QtMultimedia
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets as DCommon
import "../../components/primitives/meters"
import "../../components/primitives/surfaces"
import "../../components/primitives/text"
import "../../core/interaction"

// Fullscreen capture viewer and quick video player:
// - Video: A toggles play/pause, LT/RT seeks -/+ 5s, Y opens options, B returns.
// - Image: A cycles zoom (1x -> 2x -> 3x -> 1x), D-pad pans, Y opens options, B returns.
Item {
    id: modal

    property var entry: null
    property var layerManager: null
    property var navigationManager: null
    property var iconsPadManager: null
    property var styleTokens: null
    property var motionTokens: null
    property var i18n: null
    property string layerName: "capture-expanded"

    readonly property bool isOpen: layerManager ? layerManager.isLayerActive(layerName) : false
    readonly property string kind: entry?.kind ?? "screenshot"
    readonly property bool isVideo: entry?.isVideo === true && (entry?.mediaUrl ?? "") !== ""
    readonly property url imageSource: (isOpen && !isVideo) ? (entry?.previewArtwork ?? entry?.artwork ?? "") : ""
    readonly property bool hasImage: !isVideo && imageSource.toString() !== "" && photo.status === Image.Ready
    readonly property bool videoPlaying: isVideo && videoPlayer.playbackState === MediaPlayer.PlayingState

    property real zoomLevel: 1.0
    property real panX: 0
    property real panY: 0
    readonly property real panStep: 110
    readonly property int seekStepMs: 5000

    signal optionsRequested()

    function tr(key, fallback) {
        return i18n ? i18n.t(key, fallback) : fallback
    }

    function kindText(kindValue) {
        return tr("captures.kind." + kindValue, kindValue)
    }

    function resetView() {
        zoomLevel = 1.0
        panX = 0
        panY = 0
    }

    function togglePlayPause() {
        if (!isVideo)
            return
        if (videoPlayer.playbackState === MediaPlayer.PlayingState)
            videoPlayer.pause()
        else
            videoPlayer.play()
    }

    function seekBy(deltaMs) {
        if (!isVideo)
            return
        const maxPos = Math.max(0, videoPlayer.duration)
        const target = Math.max(0, Math.min(maxPos, videoPlayer.position + deltaMs))
        videoPlayer.position = target
    }

    function cycleZoom() {
        if (isVideo) {
            togglePlayPause()
            return
        }
        if (zoomLevel < 1.5)
            zoomLevel = 2.0
        else if (zoomLevel < 2.5)
            zoomLevel = 3.0
        else
            resetView()
        _clampPan()
    }

    function panBy(dx, dy) {
        if (isVideo || zoomLevel <= 1.0)
            return
        panX += dx
        panY += dy
        _clampPan()
    }

    function _clampPan() {
        if (zoomLevel <= 1.0) {
            panX = 0
            panY = 0
            return
        }
        const maxX = Math.max(0, (viewport.width * (zoomLevel - 1.0)) / 2)
        const maxY = Math.max(0, (viewport.height * (zoomLevel - 1.0)) / 2)
        panX = Math.max(-maxX, Math.min(maxX, panX))
        panY = Math.max(-maxY, Math.min(maxY, panY))
    }

    anchors.fill: parent
    visible: isOpen
    z: 150

    onIsOpenChanged: {
        if (isOpen) {
            if (isVideo)
                videoPlayer.play()
        } else {
            videoPlayer.stop()
            resetView()
        }
    }

    onEntryChanged: {
        resetView()
        if (isOpen && isVideo)
            videoPlayer.play()
        else
            videoPlayer.stop()
    }

    onVisibleChanged: {
        if (visible)
            Qt.callLater(() => modal.navigationManager?.ensureFocus(modal.layerName))
    }

    MediaPlayer {
        id: videoPlayer
        source: (modal.isOpen && modal.isVideo) ? (modal.entry?.mediaUrl ?? "") : ""
        audioOutput: AudioOutput {}
        videoOutput: videoSurface
        loops: MediaPlayer.Infinite
    }

    SlantedSurface {
        id: frame
        anchors.fill: parent
        role: "card"
        skewAngle: 0
        radius: 24
        surfaceOpacity: 0.96
        styleTokens: modal.styleTokens
        motionTokens: modal.motionTokens

        Item {
            id: viewport
            anchors.fill: parent
            anchors.margins: 4
            clip: true

            VideoOutput {
                id: videoSurface
                anchors.fill: parent
                fillMode: VideoOutput.PreserveAspectFit
                visible: modal.isVideo
            }

            Image {
                id: photo
                width: viewport.width
                height: viewport.height
                x: modal.panX
                y: modal.panY
                scale: modal.zoomLevel
                transformOrigin: Item.Center
                source: modal.imageSource
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                cache: true
                smooth: true
                visible: modal.hasImage

                Behavior on scale {
                    NumberAnimation {
                        duration: modal.motionTokens ? modal.motionTokens.durationFast : 140
                        easing.type: modal.motionTokens ? modal.motionTokens.easingSnappy : Easing.OutCubic
                    }
                }
                Behavior on x {
                    NumberAnimation {
                        duration: modal.motionTokens ? modal.motionTokens.durationFast : 120
                        easing.type: modal.motionTokens ? modal.motionTokens.easingSnappy : Easing.OutCubic
                    }
                }
                Behavior on y {
                    NumberAnimation {
                        duration: modal.motionTokens ? modal.motionTokens.durationFast : 120
                        easing.type: modal.motionTokens ? modal.motionTokens.easingSnappy : Easing.OutCubic
                    }
                }
            }

            DCommon.DIcon {
                anchors.centerIn: parent
                visible: !modal.isVideo && !modal.hasImage
                name: modal.iconsPadManager && typeof modal.iconsPadManager.resolveUiName === "function"
                    ? modal.iconsPadManager.resolveUiName(modal.kind === "recording" ? "capture_video" : modal.kind === "replay" ? "capture_replay" : "capture_screenshot")
                    : ""
                size: 72
                color: modal.styleTokens ? modal.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
            }

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: modal.isVideo ? 160 : 120
                visible: Boolean(modal.entry)
                gradient: Gradient {
                    orientation: Gradient.Vertical
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.82) }
                }
            }

            Column {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: Theme.spacingXL
                spacing: Theme.spacingS
                visible: Boolean(modal.entry)

                DisplayTitle {
                    width: parent.width
                    text: modal.entry?.title ?? ""
                    elide: Text.ElideRight
                    styleTokens: modal.styleTokens
                }

                StyledText {
                    width: parent.width
                    text: [modal.entry?.game ?? "", modal.entry?.when ?? "", modal.kindText(modal.kind)].filter(p => p !== "").join(" · ")
                    elide: Text.ElideRight
                    font.pixelSize: Theme.fontSizeMedium
                    color: "#E0E0E0"
                }

                MediaProgressBar {
                    width: parent.width
                    visible: modal.isVideo
                    skewAngle: 0
                    styleTokens: modal.styleTokens
                    motionTokens: modal.motionTokens
                    hasPlayer: modal.isVideo
                    canSeek: modal.isVideo && videoPlayer.duration > 0
                    position: videoPlayer.position / 1000
                    length: videoPlayer.duration / 1000
                    progress: videoPlayer.duration > 0 ? (videoPlayer.position / videoPlayer.duration) : 0
                    onSeekRequested: ratio => {
                        if (videoPlayer.duration > 0)
                            videoPlayer.position = Math.round(ratio * videoPlayer.duration)
                    }
                }
            }

            Rectangle {
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: Theme.spacingL
                visible: modal.isVideo || modal.zoomLevel > 1.0
                radius: 14
                color: modal.styleTokens ? modal.styleTokens.surfaceColor("chrome", 0.9) : Theme.surfaceContainerHighest
                implicitWidth: badgeText.implicitWidth + Theme.spacingM * 2
                implicitHeight: badgeText.implicitHeight + 8

                StyledText {
                    id: badgeText
                    anchors.centerIn: parent
                    text: modal.isVideo
                        ? (modal.videoPlaying ? modal.tr("captures.playing", "Playing") : modal.tr("captures.paused", "Paused"))
                        : Math.round(modal.zoomLevel * 100) + "%"
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.DemiBold
                    color: modal.styleTokens ? modal.styleTokens.accentColor : Theme.primary
                }
            }

            TapHandler {
                onTapped: modal.cycleZoom()
            }
        }
    }

    FocusZone {
        id: zone
        anchors.fill: parent
        zoneId: "capture-expanded-view"
        layerName: modal.layerName
        layerManager: modal.layerManager
        navigationManager: modal.navigationManager
        defaultFocus: true
        showFocusRing: false
        subItemCount: modal.isVideo ? 2 : 0
        actionHints: {
            const hints = []
            if (modal.isVideo) {
                hints.push({
                    action: "I.Accept",
                    labelKey: modal.videoPlaying ? "captures.pause" : "captures.play",
                    fallback: modal.videoPlaying ? "Pause" : "Play"
                })
                hints.push({ action: "I.ActionOption.L", labelKey: "captures.seek_back", fallback: "-5s" })
                hints.push({ action: "I.ActionOption.R", labelKey: "captures.seek_forward", fallback: "+5s" })
            } else {
                hints.push({
                    action: "I.Accept",
                    labelKey: modal.zoomLevel >= 3.0 ? "captures.zoom_reset" : "captures.zoom",
                    fallback: modal.zoomLevel >= 3.0 ? "Reset zoom" : "Zoom"
                })
                if (modal.zoomLevel > 1.0)
                    hints.push({ action: "I.Dpad.Up", labelKey: "captures.pan", fallback: "Pan" })
            }
            if (modal.entry)
                hints.push({ action: "I.Options", labelKey: "captures.options", fallback: "Capture options" })
            return hints
        }
        onActivated: modal.cycleZoom()
        onSubItemCycled: (index, delta) => modal.seekBy(delta * modal.seekStepMs)
        onOptionsTriggered: {
            if (modal.entry)
                modal.optionsRequested()
        }
        onDpadUnhandled: direction => {
            if (direction === "up")
                modal.panBy(0, modal.panStep)
            else if (direction === "down")
                modal.panBy(0, -modal.panStep)
            else if (direction === "left")
                modal.panBy(modal.panStep, 0)
            else if (direction === "right")
                modal.panBy(-modal.panStep, 0)
        }
    }
}
