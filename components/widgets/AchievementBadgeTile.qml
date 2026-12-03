pragma ComponentBehavior: Bound
import QtQuick
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets as DCommon
import "../primitives/surfaces"

// Single achievement badge tile for the achievements grid. Uses cached
// local badge images when available and dims locked badges.
Item {
    id: tile

    property var entry: null
    property bool focused: false
    property bool selected: false
    property bool pinned: false
    property var styleTokens: null
    property var motionTokens: null
    property var iconsPadManager: null

    signal picked(var entry, int index)

    property int itemIndex: -1

    readonly property bool unlocked: entry?.unlocked === true
    readonly property string badgeUrl: entry?.icon ?? ""

    Accessible.role: Accessible.Button
    Accessible.name: entry?.title ?? ""
    Accessible.selected: selected
    Accessible.focused: focused

    SlantedSurface {
        anchors.fill: parent
        role: "card"
        contained: true
        skewAngle: 0
        radius: 14
        surfaceOpacity: tile.unlocked ? 0.9 : 0.55
        focused: tile.focused
        selected: tile.selected
        styleTokens: tile.styleTokens
        motionTokens: tile.motionTokens

        Image {
            id: badgeImage
            anchors.fill: parent
            anchors.margins: 6
            source: tile.badgeUrl
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            cache: true
            smooth: true
            opacity: tile.unlocked ? 1.0 : 0.45
            visible: tile.badgeUrl !== "" && status === Image.Ready
        }

        DCommon.DIcon {
            anchors.centerIn: parent
            visible: badgeImage.status !== Image.Ready
            name: tile.iconsPadManager && typeof tile.iconsPadManager.resolveUiName === "function"
                ? tile.iconsPadManager.resolveUiName("achievements")
                : ""
            size: 28
            color: tile.unlocked
                ? (tile.styleTokens ? tile.styleTokens.accentColor : Theme.primary)
                : (tile.styleTokens ? tile.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant)
        }

        Rectangle {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 6
            width: 8
            height: 8
            radius: 4
            visible: tile.unlocked
            color: tile.styleTokens ? tile.styleTokens.accentColor : Theme.primary
        }

        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.margins: 6
            width: 10
            height: 10
            radius: 5
            visible: tile.pinned
            color: tile.styleTokens ? tile.styleTokens.m3SecondaryContainer : Theme.secondaryContainer
            border.width: 1.5
            border.color: tile.styleTokens ? tile.styleTokens.accentColor : Theme.primary
        }

        TapHandler {
            onTapped: tile.picked(tile.entry, tile.itemIndex)
        }
    }
}
