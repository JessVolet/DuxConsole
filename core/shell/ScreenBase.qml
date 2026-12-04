import QtQuick
import qs.Common

Item {
    id: screen

    property string screenId: ""
    property string title: ""
    property var inputManager: null
    property var layerManager: null
    property var navigationManager: null
    property var iconsPadManager: null
    property var i18n: null
    property var styleTokens: null
    property var motionTokens: null
    property var windowManager: null
    property var windowIconProvider: null
    property var controllerService: null
    property var mediaService: null
    property var audioService: null
    property var lyricsAdapter: null
    property var captureService: null
    property var achievementService: null
    property var settingsService: null
    property var libraryService: null
    property var registry: null
    property bool screenActive: false
    property int currentSlideIndex: 0
    property var screenActionHints: []

    // Design reference: the layouts are authored at this size and scaled down
    // uniformly for smaller outputs. theme.scale can fine-tune the result.
    readonly property real designWidth: 1600
    readonly property real designHeight: 860
    readonly property real viewportScale: Math.min(1, Math.min(width / designWidth, height / designHeight))
    readonly property real contentScale: Math.max(0.5, Math.min(1.25, viewportScale * (styleTokens?.uiScale ?? 1)))
    default property alias content: contentArea.data

    signal closeOverlayRequested()

    anchors.fill: parent

    function tr(key, fallback) {
        return i18n ? i18n.t(key, fallback) : (fallback ?? key)
    }

    function handleScreenAction(action, payload) {
        return false
    }

    Item {
        id: body
        anchors.fill: parent

        Item {
            id: scaledContent
            width: body.width / screen.contentScale
            height: body.height / screen.contentScale
            scale: screen.contentScale
            transformOrigin: Item.TopLeft

            Item {
                id: contentArea
                anchors.fill: parent
                anchors.margins: Theme.spacingXL
            }
        }
    }
}
