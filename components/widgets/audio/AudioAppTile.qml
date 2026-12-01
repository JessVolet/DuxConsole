pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.Common
import qs.Widgets
import "../../primitives/surfaces"

// One application in the Sound mixer carousel. CarouselView injects index,
// selected, focused and itemData through its loader bindings.
SlantedSurface {
    id: tile

    property int index: 0
    property var itemData: null
    property var i18n: null

    readonly property var app: itemData && typeof itemData === "object" ? itemData : null
    readonly property string appId: app?.appId ?? ""
    readonly property string title: app?.title ?? ""
    readonly property real volume: Number(app?.volume ?? 0)
    readonly property bool muted: app?.muted === true
    readonly property url iconSource: appId !== "" ? Quickshell.iconPath(appId, true) : ""
    readonly property color contentColor: styleTokens ? styleTokens.onSurfaceColor("card") : Theme.onSurface
    readonly property color mutedContentColor: styleTokens ? styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant

    signal picked(var itemData)

    function tr(key, fallback) {
        return i18n ? i18n.t(key, fallback) : fallback
    }

    role: "card"
    contained: true
    implicitHeight: 170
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
            height: 44

            Image {
                id: appIcon
                anchors.centerIn: parent
                width: 40
                height: 40
                source: tile.iconSource
                sourceSize: Qt.size(80, 80)
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                visible: status === Image.Ready
            }

            StyledText {
                anchors.centerIn: parent
                visible: appIcon.status !== Image.Ready
                text: (tile.title || "?").charAt(0).toUpperCase()
                font.pixelSize: 28
                font.weight: Font.Bold
                color: tile.mutedContentColor
            }
        }

        StyledText {
            width: parent.width
            text: tile.muted ? tile.tr("audio.muted", "Muted") : Math.round(tile.volume * 100) + "%"
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: Theme.fontSizeLarge
            font.weight: Font.Bold
            elide: Text.ElideRight
            color: tile.muted ? tile.mutedContentColor : tile.contentColor
        }

        StyledText {
            width: parent.width
            text: tile.title
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: Theme.fontSizeSmall
            color: tile.contentColor
            opacity: 0.8
            elide: Text.ElideRight
        }

        Rectangle {
            width: parent.width
            height: 4
            radius: 2
            color: tile.styleTokens ? tile.styleTokens.m3OutlineVariant : Theme.outlineVariant

            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, tile.muted ? 0 : tile.volume))
                height: parent.height
                radius: 2
                color: tile.styleTokens ? tile.styleTokens.m3Primary : Theme.primary
            }
        }
    }

    TapHandler {
        onTapped: tile.picked(tile.itemData)
    }
}
