pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets as DCommon
import "../../primitives/surfaces"

// One application inside the Sound carousel. CarouselView injects index,
// selected, focused and itemData.
SlantedSurface {
    id: tile

    property int index: 0
    property var itemData: null
    property var iconsPadManager: null

    readonly property var app: itemData && typeof itemData === "object" ? itemData : null
    readonly property string appId: app?.appId ?? ""
    readonly property string title: app?.title ?? ""
    readonly property real volume: Number(app?.volume ?? 0)
    readonly property bool muted: app?.muted === true
    readonly property url iconSource: appId !== "" ? Quickshell.iconPath(appId, true) : ""
    readonly property string fallbackIcon: iconsPadManager
        && typeof iconsPadManager.resolveUiName === "function"
        ? iconsPadManager.resolveUiName("apps") : ""

    signal picked(var itemData)

    role: "card"
    contained: true
    surfaceOpacity: selected ? 0.95 : 1.0
    implicitHeight: 170
    Accessible.role: Accessible.Button
    Accessible.name: title + " " + (muted ? "—" : Math.round(volume * 100) + "%")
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
                sourceSize.width: 80
                sourceSize.height: 80
                fillMode: Image.PreserveAspectFit
                asynchronous: true
            }

            DCommon.DIcon {
                anchors.centerIn: parent
                visible: appIcon.status !== Image.Ready
                name: tile.fallbackIcon
                size: 32
                color: tile.styleTokens ? tile.styleTokens.onSurfaceColor("card") : Theme.onSurface
            }
        }

        StyledText {
            width: parent.width
            text: tile.muted ? "—" : Math.round(tile.volume * 100) + "%"
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: Theme.fontSizeLarge
            font.weight: Font.Bold
            color: tile.styleTokens ? tile.styleTokens.onSurfaceColor("card") : Theme.onSurface
        }

        StyledText {
            width: parent.width
            text: tile.title
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: Theme.fontSizeSmall
            color: tile.styleTokens ? tile.styleTokens.onSurfaceColor("card") : Theme.onSurface
            opacity: 0.8
            elide: Text.ElideRight
            maximumLineCount: 1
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
