pragma ComponentBehavior: Bound
import QtQuick
import qs.Common
import ".."
import "../../primitives/buttons"
import "../../primitives/text"

// Sound composition in Home's layout language: hero top-left, larger shared
// MediaPlayerCard on the top-right rail, adaptive device lists below it and
// the app mixer as a bottom carousel. The knob stage stays on the left.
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
    readonly property real heroScale: Math.max(0.48, Math.min(0.75, width / 1920, height / 870))
    readonly property string summary: {
        const parts = [];
        if (activeOutput)
            parts.push(activeOutput.title + " " + Math.round(activeOutput.volume * 100) + "%");
        if (activeInput)
            parts.push(activeInput.title + " " + Math.round(activeInput.volume * 100) + "%");
        return parts.join(" · ");
    }

    function tr(key, fallback) {
        return i18n ? i18n.t(key, fallback) : fallback;
    }
    function connectWidget(widget) {
        widget.activationRequested.connect(key => audioService?.activate(key));
        widget.optionsRequested.connect((key, source) => options.open(key, source));
    }
    function linkZones() {
        mediaCard.focusZone.navDown = outputs.focusZone
        outputs.focusZone.navUp = mediaCard.focusZone
        outputs.focusZone.navDown = inputs.focusZone
        outputs.focusZone.navLeft = apps.focusZone
        inputs.focusZone.navUp = outputs.focusZone
        inputs.focusZone.navDown = apps.focusZone
        inputs.focusZone.navLeft = apps.focusZone
        apps.focusZone.navUp = inputs.focusZone
        apps.focusZone.navRight = inputs.focusZone
    }
    Component.onCompleted: {
        for (const widget of [outputs, inputs])
            connectWidget(widget);
        linkZones();
    }

    Item {
        id: pageLayout
        anchors.fill: parent
        anchors.leftMargin: controls.width * 0.024
        anchors.rightMargin: controls.width * 0.024

        SessionHero {
            id: header
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.topMargin: pageLayout.height * 0.08
            width: Math.min(860, pageLayout.width - mediaCard.width - Theme.spacingXL)
            scaleFactor: controls.heroScale
            styleTokens: controls.styleTokens
            fallbackTitle: controls.tr("nav.sound", "Sound")
            session: ({
                title: controls.tr("nav.sound", "Sound"),
                metadata: [controls.summary]
            })
        }

        MediaPlayerCard {
            id: mediaCard
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.topMargin: header.anchors.topMargin
            width: Math.min(460, pageLayout.width * 0.34)
            height: 132
            hiddenVisual: controls.mediaTransformActive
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

        // No tonal card here: like Home's hero, the knob and target text
        // float on the left stage, so there is no large empty panel.
        Item {
            id: knobStage
            anchors.left: parent.left
            anchors.right: mediaCard.left
            anchors.rightMargin: Theme.spacingXL
            anchors.top: header.bottom
            anchors.topMargin: Theme.spacingL
            anchors.bottom: apps.top
            anchors.bottomMargin: Theme.spacingL

            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                spacing: Theme.spacingXL

                AngularVolumeKnob {
                    id: knob
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(280, knobStage.height)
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
                            controls.audioService?.setMuted(targetKey, !controls.focusedTarget.muted);
                    }
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(0, parent.width - knob.width - Theme.spacingXL)
                    spacing: Theme.spacingM

                    SectionTitle {
                        width: parent.width
                        title: controls.focusedTarget?.title ?? controls.tr("audio.select_target", "Select an audio target")
                        subtitle: controls.audioService?.error ? controls.tr("audio.operation_failed", "Audio operation failed") : controls.tr("audio.knob_hint", "Right stick: volume · R3: mute")
                        titleSize: Theme.fontSizeXLarge
                        styleTokens: controls.styleTokens
                    }

                    ActionPill {
                        glyphAction: "I.PressStick.R"
                        iconsPadManager: controls.iconsPadManager
                        styleTokens: controls.styleTokens
                        text: knob.muted ? controls.tr("audio.unmute", "Unmute") : controls.tr("audio.mute", "Mute")
                        enabled: knob.enabled
                        primary: true
                        onClicked: knob.mute()
                    }
                }
            }
        }

        AudioPanel {
            id: outputsPanel
            anchors.right: parent.right
            anchors.top: mediaCard.bottom
            anchors.topMargin: Theme.spacingL
            width: mediaCard.width
            height: outputs.implicitHeight + outputsPanel.padding * 2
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
            anchors.top: outputsPanel.bottom
            anchors.topMargin: Theme.spacingM
            width: mediaCard.width
            height: inputs.implicitHeight + inputsPanel.padding * 2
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

        AppVolumeMixer {
            id: apps
            anchors.left: parent.left
            anchors.right: mediaCard.left
            anchors.rightMargin: Theme.spacingXL
            anchors.bottom: parent.bottom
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
                return;
            if (action === controls.inputManager.config?.analog?.right?.action)
                knob.handleStick(payload?.x, payload?.y);
            else if (action === "I.PressStick.R")
                knob.mute();
        }
        function onAnalogReset() {
            knob.resetInput();
        }
    }
}
