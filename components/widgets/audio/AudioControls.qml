pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Widgets
import ".."
import "../../primitives/buttons"
import "../../primitives/text"

// Sound composition built from the existing system: Home's MediaPlayerCard,
// the shared audio lists for devices and a CarouselView app mixer.
Item {
    id: controls

    property var audioService: null
    property var mediaService: null
    property var lyricsAdapter: null
    property var inputManager: null
    property var layerManager: null
    property var navigationManager: null
    property var iconsPadManager: null
    property var styleTokens: null
    property var motionTokens: null
    property var i18n: null
    property string layerName: "dashboard"
    property bool mediaTransformActive: false
    property bool screenActive: true

    readonly property alias mediaCard: mediaCard
    signal mediaExpandRequested()

    readonly property var focusedTarget: layerManager?.activeZone === apps.focusZone ? apps.selectedTarget : layerManager?.activeZone === outputs.focusZone ? outputs.selectedTarget : layerManager?.activeZone === inputs.focusZone ? inputs.selectedTarget : null
    readonly property var activeOutput: (audioService?.outputs ?? []).find(target => target.active) ?? null
    readonly property var activeInput: (audioService?.inputs ?? []).find(target => target.active) ?? null
    readonly property string summary: {
        const parts = []
        if (activeOutput)
            parts.push(activeOutput.title + " " + Math.round(activeOutput.volume * 100) + "%")
        if (activeInput)
            parts.push(activeInput.title + " " + Math.round(activeInput.volume * 100) + "%")
        return parts.join(" · ")
    }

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
        for (const widget of [outputs, inputs])
            connectWidget(widget)
        linkZones()
    }

    SectionTitle {
        id: header
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Theme.spacingXL
        anchors.rightMargin: Theme.spacingXL
        title: controls.tr("nav.sound", "Sound")
        subtitle: controls.summary
        titleSize: Theme.fontSizeXXLarge
        styleTokens: controls.styleTokens
    }

    Item {
        id: content
        anchors.top: header.bottom
        anchors.topMargin: Theme.spacingL
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: Theme.spacingXL
        anchors.rightMargin: Theme.spacingXL

        AudioPanel {
            id: knobPanel
            anchors.left: parent.left
            anchors.top: parent.top
            width: Math.min(460, parent.width * 0.34)
            height: 300
            padding: Theme.spacingXL
            styleTokens: controls.styleTokens

            Row {
                anchors.fill: parent
                spacing: Theme.spacingL

                AngularVolumeKnob {
                    id: knob
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(parent.height, 210)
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
                    spacing: Theme.spacingS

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
            id: appsPanel
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            width: parent.width * 0.72
            height: 300
            padding: Theme.spacingL
            styleTokens: controls.styleTokens

            AudioAppCarousel {
                id: apps
                anchors.fill: parent
                audioService: controls.audioService
                layerManager: controls.layerManager
                navigationManager: controls.navigationManager
                iconsPadManager: controls.iconsPadManager
                styleTokens: controls.styleTokens
                motionTokens: controls.motionTokens
                i18n: controls.i18n
                screenActive: controls.screenActive
                defaultFocus: true
            }
        }

        MediaPlayerCard {
            id: mediaCard
            anchors.right: parent.right
            anchors.top: parent.top
            width: 360
            height: 104
            hiddenVisual: controls.mediaTransformActive
            defaultFocus: false
            zoneId: "sound-media"
            layerName: controls.layerName
            mediaService: controls.mediaService
            lyricsAdapter: controls.lyricsAdapter
            iconsPadManager: controls.iconsPadManager
            layerManager: controls.layerManager
            navigationManager: controls.navigationManager
            styleTokens: controls.styleTokens
            motionTokens: controls.motionTokens
            i18n: controls.i18n
            screenActive: controls.screenActive
            onExpandRequested: controls.mediaExpandRequested()
        }

        AudioPanel {
            id: outputsPanel
            anchors.right: parent.right
            anchors.top: mediaCard.bottom
            anchors.topMargin: Theme.spacingL
            width: 360
            height: 220
            padding: Theme.spacingL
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
            anchors.top: outputsPanel.bottom
            anchors.topMargin: Theme.spacingL
            width: 360
            height: 220
            padding: Theme.spacingL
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
