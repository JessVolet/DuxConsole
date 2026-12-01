pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets as DCommon

// Ephemeral notices anchored by the owner. It never takes focus or blocks input.
Item {
    id: host

    property var styleTokens: null
    property var motionTokens: null
    property var iconsPadManager: null
    property real maxWidth: 420

    readonly property int count: toastModel.count

    function show(message, kind, durationMs) {
        if (!message)
            return
        if (toastModel.count >= 2)
            toastModel.remove(0)
        toastModel.append({
            message: String(message),
            kind: kind || "info",
            duration: Math.max(1200, durationMs || (kind === "error" ? 4000 : 2600))
        })
    }

    function clear() {
        toastModel.clear()
    }

    implicitWidth: maxWidth
    implicitHeight: column.implicitHeight
    visible: toastModel.count > 0

    ListModel {
        id: toastModel
    }

    Column {
        id: column
        width: host.width
        spacing: Theme.spacingS

        Repeater {
            model: toastModel
            delegate: Rectangle {
                id: toast

                required property int index
                required property string message
                required property string kind
                required property int duration

                readonly property color accent: {
                    if (kind === "error")
                        return host.styleTokens ? host.styleTokens.errorColor : Theme.error
                    if (kind === "success" || kind === "warning" || kind === "info")
                        return host.styleTokens ? host.styleTokens.m3Primary : Theme.primary
                    return host.styleTokens ? host.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
                }

                width: host.width
                height: Math.max(52, text.implicitHeight + Theme.spacingL * 2)
                radius: Theme.cornerRadius
                color: host.styleTokens ? host.styleTokens.m3SurfaceHigh : Theme.surfaceContainerHigh
                opacity: 0
                Accessible.role: Accessible.AlertMessage
                Accessible.name: message

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: 4
                    radius: 2
                    color: toast.accent
                }

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.spacingL + 4
                    anchors.rightMargin: Theme.spacingL
                    spacing: Theme.spacingM

                    DCommon.DIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: host.iconsPadManager !== null
                        name: host.iconsPadManager ? host.iconsPadManager.resolveUiName(toast.kind) : ""
                        size: 20
                        color: toast.accent
                    }

                    StyledText {
                        id: text
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(0, parent.width - 20 - Theme.spacingM)
                        text: toast.message
                        wrapMode: Text.Wrap
                        elide: Text.ElideRight
                        maximumLineCount: 2
                        font.pixelSize: Theme.fontSizeMedium
                        color: host.styleTokens ? host.styleTokens.m3OnSurface : Theme.onSurface
                    }
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: host.motionTokens ? host.motionTokens.fadeInDuration : 0
                        easing.type: host.motionTokens ? host.motionTokens.fadeInEasing : Easing.Linear
                    }
                }

                Component.onCompleted: opacity = 1

                Timer {
                    interval: toast.duration
                    running: true
                    onTriggered: {
                        if (toast.index >= 0 && toast.index < toastModel.count)
                            toastModel.remove(toast.index)
                    }
                }
            }
        }
    }
}
