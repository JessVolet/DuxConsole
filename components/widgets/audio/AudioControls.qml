pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Widgets
import ".."
import "../../primitives/buttons"

// Sound composition: knob + app strip on the left, player and devices on the
// right. Data and hardware stay in AudioControlService; this file only wires
// widgets, focus zones and the right-stick knob.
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

    function tr(key, fallback) {
        return i18n ? i18n.t(key, fallback) : fallback
    }

    function connectWidget(widget) {
        widget.activationRequested.connect(key => audioService?.activate(key))
        widget.optionsRequested.connect((key, source) => options.open(key, source))
    }

    Component.onCompleted: {
        for (const widget of [apps, outputs, inputs])
            connectWidget(widget)
    }

    Row {
        id: layout
        anchors.fill: parent
        spacing: Theme.spacingL

        Column {
            width: Math.round(parent.width * 0.44)
            height: parent.height
            spacing: Theme.spacingL

            AudioPanel {
                width: parent.width
                height: Math.round(parent.height * 0.58)
                padding: Theme.spacingXL
                styleTokens: controls.styleTokens

                Row {
                    anchors.fill: parent
                    spacing: Theme.spacingL

                    AngularVolumeKnob {
                        id: knob
                        width: Math.min(parent.height, parent.width * 0.58)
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
                        width: Math.max(0, parent.width - knob.width - Theme.spacingL)
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Theme.spacingM

                        StyledText {
                            width: parent.width
                            text: controls.focusedTarget?.title
                                ?? controls.tr("audio.select_target", "Select an audio target")
                            font.pixelSize: Theme.fontSizeXLarge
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
                width: parent.width
                height: Math.max(180, Math.min(240, Math.round(parent.height * 0.30)))
                padding: Theme.spacingL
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
        }

        Column {
            width: Math.max(0, parent.width - Math.round(parent.width * 0.44) - Theme.spacingL)
            height: parent.height
            spacing: Theme.spacingL

            AudioNowPlaying {
                id: mediaCard
                width: parent.width
                height: Math.max(104, Math.round(parent.height * 0.16))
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
                width: parent.width
                height: Math.max(140, Math.min(180, Math.round((parent.height - mediaCard.height - Theme.spacingL * 2) / 2)))
                padding: Theme.spacingL
                styleTokens: controls.styleTokens

                AudioOutputSelector {
                    id: outputs
                    anchors.fill: parent
                    layerManager: controls.layerManager
                    navigationManager: controls.navigationManager
                    iconsPadManager: controls.iconsPadManager
                    styleTokens: controls.styleTokens
                    motionTokens: controls.motionTokens
                    i18n: controls.i18n
                }
            }

            AudioPanel {
                width: parent.width
                height: Math.max(140, Math.min(180, Math.round((parent.height - mediaCard.height - Theme.spacingL * 2) / 2)))
                padding: Theme.spacingL
                styleTokens: controls.styleTokens

                AudioInputSelector {
                    id: inputs
                    anchors.fill: parent
                    layerManager: controls.layerManager
                    navigationManager: controls.navigationManager
                    iconsPadManager: controls.iconsPadManager
                    styleTokens: controls.styleTokens
                    motionTokens: controls.motionTokens
                    i18n: controls.i18n
                }
            }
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
