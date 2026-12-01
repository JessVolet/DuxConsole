import QtQuick
import qs.Common
import qs.Widgets
import "../surfaces"
import "../feedback"

// Artwork with a fixed aspect ratio and a skeleton while loading. The caller
// resolves the fallback chain (hero -> cover -> icon) before setting source.
Item {
    id: media

    property url source: ""
    property string shape: "rect"        // "rect" | "slanted"
    property real aspectRatio: 2 / 3
    property int radius: Theme.cornerRadius
    property int fillMode: Image.PreserveAspectCrop
    property string fallbackText: ""
    property var styleTokens: null
    property var motionTokens: null
    property bool selected: false
    property bool focused: false
    property bool screenActive: true

    readonly property bool slanted: shape === "slanted"
    readonly property bool hasImage: slanted ? slantedImage.hasImage : image.status === Image.Ready
    readonly property bool loading: source.toString() !== ""
        && !hasImage
        && (slanted ? slantedImage.isLoading : image.status === Image.Loading)

    implicitHeight: aspectRatio > 0 && width > 0 ? width / aspectRatio : 0
    Accessible.ignored: true

    SlantedImage {
        id: slantedImage
        anchors.fill: parent
        visible: media.slanted
        source: media.source
        fallbackText: media.fallbackText
        fillMode: media.fillMode
        radius: media.radius
        selected: media.selected
        focused: media.focused
        styleTokens: media.styleTokens
        motionTokens: media.motionTokens
    }

    Rectangle {
        id: backdrop
        anchors.fill: parent
        visible: !media.slanted
        radius: media.radius
        color: media.styleTokens ? media.styleTokens.m3SurfaceContainer : Theme.surfaceContainer
    }

    Image {
        id: image
        anchors.fill: parent
        visible: !media.slanted && status === Image.Ready
        source: media.source
        fillMode: media.fillMode
        asynchronous: true
        smooth: true
        sourceSize.width: Math.max(1, Math.round(width))
        sourceSize.height: Math.max(1, Math.round(height))
    }

    StyledText {
        anchors.centerIn: parent
        width: parent.width * 0.75
        visible: !media.slanted && !media.hasImage && media.fallbackText !== ""
        text: media.fallbackText
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        maximumLineCount: 2
        elide: Text.ElideRight
        font.pixelSize: Theme.fontSizeMedium
        font.weight: Font.DemiBold
        color: media.styleTokens ? media.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
    }

    SkeletonBlock {
        anchors.fill: parent
        visible: media.loading
        cornerRadius: media.radius
        styleTokens: media.styleTokens
        motionTokens: media.motionTokens
        active: media.screenActive
    }

    Rectangle {
        anchors.fill: parent
        visible: !media.slanted && (media.focused || media.selected)
        color: "transparent"
        radius: media.radius
        border.width: media.focused ? 3 : 2
        border.color: media.styleTokens ? media.styleTokens.m3Primary : Theme.primary
    }
}
