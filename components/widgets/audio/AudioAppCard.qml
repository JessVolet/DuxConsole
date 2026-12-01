import QtQuick
import Quickshell
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets as DCommon

// One application in the Sound mixer strip. Selection and focus are owned by
// the strip; this card only draws the target and its volume.
Rectangle {
    id: card

    property var itemData: null
    property bool selected: false
    property bool focused: false
    property var styleTokens: null
    property var motionTokens: null
    property var iconsPadManager: null
    property var i18n: null

    readonly property string appId: itemData?.appId ?? ""
    readonly property string title: itemData?.title ?? ""
    readonly property real volume: Number(itemData?.volume ?? 0)
    readonly property bool muted: itemData?.muted === true
    readonly property url iconSource: appId !== "" ? Quickshell.iconPath(appId, true) : ""
    readonly property string fallbackIcon: iconsPadManager
        && typeof iconsPadManager.resolveUiName === "function"
        ? iconsPadManager.resolveUiName("apps") : ""

    function tr(key, fallback) {
        return i18n ? i18n.t(key, fallback) : fallback
    }

    radius: 18
    color: styleTokens
        ? (selected ? styleTokens.m3SurfaceHigh : styleTokens.m3SurfaceContainer)
        : Theme.surfaceContainer
    border.width: focused ? 2 : 0
    border.color: styleTokens ? styleTokens.m3Primary : Theme.primary
    Accessible.role: Accessible.Button
    Accessible.name: title + " " + (muted ? tr("audio.muted", "Muted") : Math.round(volume * 100) + "%")
    Accessible.selected: selected
    Accessible.focused: focused

    Column {
        anchors.fill: parent
        anchors.margins: Theme.spacingM
        spacing: Theme.spacingXS

        Item {
            width: parent.width
            height: 32

            Image {
                id: appIcon
                anchors.centerIn: parent
                width: 28
                height: 28
                source: card.iconSource
                sourceSize.width: 56
                sourceSize.height: 56
                fillMode: Image.PreserveAspectFit
                asynchronous: true
            }

            DCommon.DIcon {
                anchors.centerIn: parent
                visible: appIcon.status !== Image.Ready
                name: card.fallbackIcon
                size: 24
                color: card.styleTokens ? card.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
            }
        }

        StyledText {
            width: parent.width
            text: card.muted
                ? card.tr("audio.muted", "Muted")
                : Math.round(card.volume * 100) + "%"
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Bold
            color: card.styleTokens ? card.styleTokens.m3OnSurface : Theme.onSurface
            elide: Text.ElideRight
            maximumLineCount: 1
        }

        StyledText {
            width: parent.width
            text: card.title
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: Theme.fontSizeSmall
            color: card.styleTokens ? card.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
            elide: Text.ElideRight
            maximumLineCount: 1
        }

        Rectangle {
            width: parent.width
            height: 4
            radius: 2
            color: card.styleTokens ? card.styleTokens.m3OutlineVariant : Theme.outlineVariant

            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, card.muted ? 0 : card.volume))
                height: parent.height
                radius: 2
                color: card.styleTokens ? card.styleTokens.m3Primary : Theme.primary
            }
        }
    }
}
