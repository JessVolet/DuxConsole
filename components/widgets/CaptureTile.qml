pragma ComponentBehavior: Bound
import QtQuick
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets as DCommon
import "../primitives/surfaces"

// One capture in the L gallery: lightweight SlantedSurface card with cached
// thumbnail image (no MultiEffect shader per tile) and kind icon fallback.
SlantedSurface {
    id: tile

    property var entry: null
    property var i18n: null
    property var iconsPadManager: null

    readonly property string kind: entry?.kind ?? "screenshot"
    readonly property string kindIcon: iconsPadManager && typeof iconsPadManager.resolveUiName === "function"
        ? iconsPadManager.resolveUiName(kind === "recording" ? "capture_video" : kind === "replay" ? "capture_replay" : "capture_screenshot")
        : ""
    readonly property url artworkUrl: entry?.artwork ?? ""
    readonly property bool hasImage: artworkUrl.toString() !== "" && thumb.status === Image.Ready
    readonly property color captionColor: styleTokens ? styleTokens.onSurfaceColor("card") : Theme.onSurface

    signal picked(var entry)

    role: "card"
    contained: true
    skewAngle: 0
    radius: 18
    Accessible.role: Accessible.Button
    Accessible.name: entry?.title ?? ""
    Accessible.selected: selected
    Accessible.focused: focused

    Item {
        anchors.fill: parent
        anchors.margins: tile.borderWidth > 0 ? tile.borderWidth : 2
        clip: true

        Image {
            id: thumb
            anchors.fill: parent
            source: tile.artworkUrl
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            smooth: true
            visible: tile.hasImage
        }

        Rectangle {
            anchors.fill: parent
            visible: tile.hasImage
            gradient: Gradient {
                orientation: Gradient.Vertical
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.55; color: Qt.rgba(0, 0, 0, 0.18) }
                GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.72) }
            }
        }
    }

    DCommon.DIcon {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -8
        visible: !tile.hasImage
        name: tile.kindIcon
        size: 36
        color: tile.styleTokens ? tile.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
    }

    DCommon.DIcon {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: Theme.spacingS
        visible: tile.entry?.favorite === true
        name: tile.iconsPadManager && typeof tile.iconsPadManager.resolveUiName === "function" ? tile.iconsPadManager.resolveUiName("capture_favorite") : ""
        size: 18
        color: tile.styleTokens ? tile.styleTokens.accentColor : Theme.primary
    }

    StyledText {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.right: durationLabel.left
        anchors.margins: Theme.spacingS
        visible: tile.entry?.title !== undefined && tile.entry?.title !== ""
        text: tile.entry?.title ?? ""
        elide: Text.ElideRight
        font.pixelSize: Theme.fontSizeSmall
        color: tile.hasImage ? "#FFFFFF" : tile.captionColor
    }

    StyledText {
        id: durationLabel
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Theme.spacingS
        visible: text !== ""
        text: tile.entry?.duration ?? ""
        font.pixelSize: Theme.fontSizeSmall
        color: tile.hasImage ? "#E0E0E0" : (tile.styleTokens ? tile.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant)
    }

    TapHandler {
        onTapped: tile.picked(tile.entry)
    }
}
