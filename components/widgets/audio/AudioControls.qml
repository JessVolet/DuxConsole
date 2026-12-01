pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Widgets
import ".."
import "../../primitives/buttons"

// Compact Sound HUD. Modules hug the edges so the centre stays clear over the
// game, with explicit D-pad links between them. Services are untouched.
Item {
    id: controls

    property var audioService: null
    property var mediaService: null
    property var inputManager: null
    property var layerManager: null
    property var navigationManager: null
    property var iconsPadManager: null
    property var styleTokens: null
    property var motionTokens: null
    property var i18n: null
    property string layerName: "dashboard"
    property bool mediaTransformActive: false

    readonly property alias mediaCard: mediaCard
    signal mediaExpandRequested()

    readonly property var focusedTarget: layerManager?.activeZone === apps.focusZone ? apps.selectedTarget : layerManager?.activeZone === outputs.focusZone ? outputs.selectedTarget : layerManager?.activeZone === inputs.focusZone ? inputs.selectedTarget : null
    readonly property var activeOutput: (audioService?.outputs ?? []).find(target => target.active) ?? null
    readonly property var activeInput: (audioService?.inputs ?? []).find(target => target.active) ?? null

    readonly property real knobSize: 180
    readonly property real deviceWidth: Math.min(576, Math.max(420, width * 0.36))
    readonly property real deviceHeight: 115
    readonly property real appsWidth: Math.min(820, Math.max(560, width * 0.52))
    readonly property real appsHeight: 190

    function tr(key, fallback) {
        return i18n ? i18n.t(key, fallback) : fallback
    }

    function connectWidget(widget) {
        widget.activationRequested.connect(key => audioService?.activate(key))
        widget.optionsRequested.connect((key, source) => options.open(key, source))
    }

    function linkZones() {
        apps.focusZone.navUp = mediaCard.focusZone
        apps.focusZone.navRight = outputs.focusZone
        mediaCard.focusZone.navDown = outputs.focusZone
        mediaCard.focusZone.navLeft = apps.focusZone
        outputs.focusZone.navUp = mediaCard.focusZone
        outputs.focusZone.navDown = inputs.focusZone
        outputs.focusZone.navLeft = apps.focusZone
        inputs.focusZone.navUp = outputs.focusZone
        inputs.focusZone.navLeft = apps.focusZone
    }

    Component.onCompleted: {
        for (const widget of [apps, outputs, inputs])
            connectWidget(widget)
        linkZones()
    }

    AudioPanel {
        id: knobPanel
        anchors.left: parent.left
        anchors.top: parent.top
        width: 360
        height: 250
        padding: Theme.spacingL
        styleTokens: controls.styleTokens

        Row {
            anchors.fill: parent
            spacing: Theme.spacingM

            AngularVolumeKnob {
                id: knob
                anchors.verticalCenter: parent.verticalCenter
                width: controls.knobSize
                height: width
                value: controls.focusedTarget?.volume ?? 0
                maximum: controls.focusedTarget?.maxVolume ?? 1
                muted: controls.focusedTarget?.muted ?? false
                targetKey: controls.focusedTarget?.key ?? ""
                caption: controls.focusedTarget?.title ?? ""
                label: controls.tr("audio.volume", "Volume")
                mutedText: controls.tr("audio.muted", "Muted")
                inputConfig: controls.inputManager?.config?.analog?.right ?? null
                enabled: controls.visible && controls.focusedTarget !== null && Boolean(controls.focusedTarget.canSetVolume)
                styleTokens: controls.styleTokens
                onValueRequested: value => controls.audioService?.setVolume(targetKey, value)
                onMuteToggleRequested: {
                    if (controls.focusedTarget)
                        controls.audioService?.setMuted(targetKey, !controls.focusedTarget.muted)
                }
            }

            Column {
                width: Math.max(0, parent.width - knob.width - Theme.spacingM)
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.spacingXS

                StyledText {
                    width: parent.width
                    text: controls.focusedTarget?.title
                        ?? controls.tr("audio.select_target", "Select an audio target")
                    font.pixelSize: Theme.fontSizeMedium
                    font.weight: Font.Bold
                    color: controls.styleTokens ? controls.styleTokens.m3OnSurface : Theme.onSurface
                    elide: Text.ElideRight
                    maximumLineCount: 2
                    wrapMode: Text.Wrap
                }

                StyledText {
                    width: parent.width
                    text: controls.audioService?.error
                        ? controls.tr("audio.operation_failed", "Audio operation failed")
                        : controls.tr("audio.knob_hint", "Right stick: volume · R3: mute")
                    font.pixelSize: Theme.fontSizeSmall
                    color: controls.styleTokens ? controls.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
                    wrapMode: Text.Wrap
                }

                ActionPill {
                    glyphAction: "I.PressStick.R"
                    iconsPadManager: controls.iconsPadManager
                    styleTokens: controls.styleTokens
                    text: knob.muted
                        ? controls.tr("audio.unmute", "Unmute")
                        : controls.tr("audio.mute", "Mute")
                    enabled: knob.enabled
                    primary: true
                    onClicked: knob.mute()
                }
            }
        }
    }

    AudioPanel {
        id: appsPanel
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        width: controls.appsWidth
        height: controls.appsHeight
        padding: Theme.spacingM
        styleTokens: controls.styleTokens

        AppVolumeMixer {
            id: apps
            anchors.fill: parent
            audioService: controls.audioService
            layerManager: controls.layerManager
            navigationManager: controls.navigationManager
            iconsPadManager: controls.iconsPadManager
            styleTokens: controls.styleTokens
            motionTokens: controls.motionTokens
            i18n: controls.i18n
            defaultFocus: true
        }
    }

    AudioNowPlaying {
        id: mediaCard
        anchors.right: parent.right
        anchors.top: parent.top
        width: controls.deviceWidth
        height: controls.deviceHeight
        hiddenVisual: controls.mediaTransformActive
        zoneId: "sound-media"
        layerName: controls.layerName
        mediaService: controls.mediaService
        iconsPadManager: controls.iconsPadManager
        layerManager: controls.layerManager
        navigationManager: controls.navigationManager
        styleTokens: controls.styleTokens
        motionTokens: controls.motionTokens
        i18n: controls.i18n
        onExpandRequested: controls.mediaExpandRequested()
    }

    AudioPanel {
        id: outputsPanel
        anchors.right: parent.right
        anchors.bottom: inputsPanel.top
        anchors.bottomMargin: Theme.spacingM
        width: controls.deviceWidth
        height: controls.deviceHeight
        padding: Theme.spacingM
        styleTokens: controls.styleTokens

        AudioOutputSelector {
            id: outputs
            anchors.fill: parent
            audioService: controls.audioService
            layerManager: controls.layerManager
            navigationManager: controls.navigationManager
            iconsPadManager: controls.iconsPadManager
            styleTokens: controls.styleTokens
            motionTokens: controls.motionTokens
            i18n: controls.i18n
        }
    }

    AudioPanel {
        id: inputsPanel
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        width: controls.deviceWidth
        height: controls.deviceHeight
        padding: Theme.spacingM
        styleTokens: controls.styleTokens

        AudioInputSelector {
            id: inputs
            anchors.fill: parent
            audioService: controls.audioService
            layerManager: controls.layerManager
            navigationManager: controls.navigationManager
            iconsPadManager: controls.iconsPadManager
            styleTokens: controls.styleTokens
            motionTokens: controls.motionTokens
            i18n: controls.i18n
        }
    }

    AudioDeviceOptions {
        id: options
        objectName: "audio-device-options"
        audioService: controls.audioService
        layerManager: controls.layerManager
        navigationManager: controls.navigationManager
        styleTokens: controls.styleTokens
        motionTokens: controls.motionTokens
        iconsPadManager: controls.iconsPadManager
        i18n: controls.i18n
    }

    Connections {
        target: controls.inputManager
        function onTriggered(action, payload) {
            if (!knob.enabled)
                return
            if (action === controls.inputManager.config?.analog?.right?.action)
                knob.handleStick(payload?.x, payload?.y)
            else if (action === "I.PressStick.R")
                knob.mute()
        }
        function onAnalogReset() {
            knob.resetInput()
        }
    }
}
