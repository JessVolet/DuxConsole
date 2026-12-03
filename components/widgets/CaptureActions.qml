pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.Common
import qs.Widgets
import "../../core/interaction"
import "../primitives/buttons"

// Capture command block positioned below CaptureGameArt: all 3 buttons
// (screenshot, record, replay) are reachable by D-pad and triggered with X
// (I.Action), leaving A (I.Accept) free to expand/play the selected capture.
Item {
    id: actions

    property var layerManager: null
    property var navigationManager: null
    property var iconsPadManager: null
    property var styleTokens: null
    property var motionTokens: null
    property var i18n: null
    property string layerName: "dashboard"
    property bool connected: true
    property bool recording: false
    property bool replayEnabled: true
    property string lastError: ""

    readonly property alias screenshotZone: shotZone
    readonly property alias recordZone: recordZone
    readonly property alias replayZone: replayZone

    signal screenshotRequested()
    signal recordToggleRequested()
    signal replayRequested()

    function tr(key, fallback) {
        return i18n ? i18n.t(key, fallback) : fallback
    }

    implicitWidth: 300
    implicitHeight: layout.implicitHeight

    ColumnLayout {
        id: layout
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Theme.spacingM

        FocusZone {
            id: shotZone
            Layout.fillWidth: true
            Layout.preferredHeight: 62
            zoneId: "capture-shot"
            layerName: actions.layerName
            layerManager: actions.layerManager
            navigationManager: actions.navigationManager
            defaultFocus: true
            showFocusRing: false
            navDown: recordZone
            actionHints: actions.connected
                ? [{ action: "I.Action", labelKey: "captures.screenshot", fallback: "Take screenshot" }]
                : []
            onSecondaryTriggered: {
                if (actions.connected)
                    actions.screenshotRequested()
            }

            ActionButton {
                anchors.fill: parent
                role: "card"
                radius: 18
                surfaceOpacity: 0.85
                styleTokens: actions.styleTokens
                motionTokens: actions.motionTokens
                iconsPadManager: actions.iconsPadManager
                action: "I.Action"
                label: actions.tr("captures.screenshot", "Take screenshot")
                disabled: !actions.connected
                focused: shotZone.active
                TapHandler {
                    enabled: actions.connected
                    onTapped: {
                        if (shotZone.requestZoneFocus())
                            actions.screenshotRequested()
                    }
                }
            }
        }

        Row {
            Layout.fillWidth: true
            Layout.preferredHeight: 58
            spacing: Theme.spacingM

            FocusZone {
                id: recordZone
                width: (parent.width - parent.spacing) / 2
                height: parent.height
                zoneId: "capture-record"
                layerName: actions.layerName
                layerManager: actions.layerManager
                navigationManager: actions.navigationManager
                showFocusRing: false
                navUp: shotZone
                navRight: replayZone
                actionHints: actions.connected
                    ? [{ action: "I.Action", labelKey: "captures.record", fallback: "Record" }]
                    : []
                onSecondaryTriggered: {
                    if (actions.connected)
                        actions.recordToggleRequested()
                }

                ActionButton {
                    anchors.fill: parent
                    role: "card"
                    radius: 18
                    surfaceOpacity: 0.85
                    styleTokens: actions.styleTokens
                    motionTokens: actions.motionTokens
                    iconsPadManager: actions.iconsPadManager
                    action: "I.Action"
                    label: actions.recording ? actions.tr("captures.stop", "Stop") : actions.tr("captures.record", "Record")
                    selected: actions.recording
                    disabled: !actions.connected
                    focused: recordZone.active
                    TapHandler {
                        enabled: actions.connected
                        onTapped: {
                            if (recordZone.requestZoneFocus())
                                actions.recordToggleRequested()
                        }
                    }
                }
            }

            FocusZone {
                id: replayZone
                width: (parent.width - parent.spacing) / 2
                height: parent.height
                zoneId: "capture-replay"
                layerName: actions.layerName
                layerManager: actions.layerManager
                navigationManager: actions.navigationManager
                showFocusRing: false
                navUp: shotZone
                navLeft: recordZone
                actionHints: actions.connected && actions.replayEnabled
                    ? [{ action: "I.Action", labelKey: "captures.replay", fallback: "Replay 30s" }]
                    : []
                onSecondaryTriggered: {
                    if (actions.connected && actions.replayEnabled)
                        actions.replayRequested()
                }

                ActionButton {
                    anchors.fill: parent
                    role: "card"
                    radius: 18
                    surfaceOpacity: 0.85
                    styleTokens: actions.styleTokens
                    motionTokens: actions.motionTokens
                    iconsPadManager: actions.iconsPadManager
                    action: "I.Action"
                    label: actions.tr("captures.replay", "Replay 30s")
                    disabled: !actions.connected || !actions.replayEnabled
                    focused: replayZone.active
                    TapHandler {
                        enabled: actions.connected && actions.replayEnabled
                        onTapped: {
                            if (replayZone.requestZoneFocus())
                                actions.replayRequested()
                        }
                    }
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            visible: !actions.connected || actions.lastError !== ""
            text: !actions.connected
                ? actions.tr("captures.daemon_unavailable", "dconsole unavailable")
                : actions.lastError
            font.pixelSize: Theme.fontSizeSmall
            wrapMode: Text.Wrap
            color: actions.styleTokens ? actions.styleTokens.errorColor : Theme.error
        }
    }
}
