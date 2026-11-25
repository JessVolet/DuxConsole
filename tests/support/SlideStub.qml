import QtQuick

Item {
    property var inputManager: null
    property var layerManager: null
    property var navigationManager: null
    property int currentSlideIndex: 0
    property bool screenActive: false

    signal closeOverlayRequested()
}
