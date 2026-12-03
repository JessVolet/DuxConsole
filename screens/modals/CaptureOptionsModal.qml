pragma ComponentBehavior: Bound
import QtQuick
import qs.Common
import "../../components/widgets"
import "../../components/primitives/surfaces"
import "../../components/primitives/text"
import "../../core/interaction"

// Y capture options using TransformSurface anchored to the selected capture
// tile/preview. Favorite and album dispatch through CaptureService; B pops
// the layer through the global ConsoleOverlay handler.
Item {
    id: modal

    property Item sourceItem: null
    property var entry: null
    property bool connected: true
    property var layerManager: null
    property var navigationManager: null
    property var iconsPadManager: null
    property var styleTokens: null
    property var motionTokens: null
    property var i18n: null
    property string layerName: "capture-options"

    readonly property bool isOpen: layerManager ? layerManager.isLayerActive(layerName) : false
    readonly property bool transformActive: isOpen || transition.progress > 0
    readonly property real targetWidth: Math.min(440, Math.max(260, modal.width - 48))

    signal actionInvoked(string action)

    function tr(key, fallback) {
        return i18n ? i18n.t(key, fallback) : fallback
    }

    function invoke(index) {
        if (!modal.connected)
            return
        if (index === 0)
            modal.actionInvoked("favorite")
        else if (index === 1)
            modal.actionInvoked("album")
        else if (index === 3 && modal.entry?.localExists !== false)
            modal.actionInvoked("delete")
    }

    function ensureOptionsFocus() {
        if (isOpen && transition.contentReady)
            navigationManager?.ensureFocus(layerName)
    }

    anchors.fill: parent
    visible: transformActive
    z: 160

    onVisibleChanged: {
        if (visible)
            Qt.callLater(modal.ensureOptionsFocus)
    }

    Connections {
        target: transition
        function onContentReadyChanged() {
            if (transition.contentReady)
                Qt.callLater(modal.ensureOptionsFocus)
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: modal.isOpen
        onClicked: modal.layerManager?.pop()
    }

    TransformSurface {
        id: transition
        sourceItem: modal.sourceItem
        expanded: modal.isOpen
        motionTokens: modal.motionTokens
        styleTokens: modal.styleTokens
        shape: "rounded"
        expandedSize: Qt.size(
            modal.targetWidth,
            Math.min(Math.max(180, modal.height - 48), content.implicitHeight + transition.contentPadding * 2)
        )

        Column {
            id: content
            width: parent ? parent.width : (modal.targetWidth - transition.contentPadding * 2)
            spacing: Theme.spacingM
            opacity: transition.contentOpacity

            SectionTitle {
                width: parent.width
                title: modal.entry?.title ?? ""
                subtitle: modal.tr("captures.options", "Capture options")
                titleSize: Theme.fontSizeXLarge
                styleTokens: modal.styleTokens
            }

            FocusZone {
                id: zone
                width: parent.width
                height: strip.implicitHeight
                zoneId: "capture-options-list"
                layerName: modal.layerName
                layerManager: modal.layerManager
                navigationManager: modal.navigationManager
                defaultFocus: true
                showFocusRing: false
                enabled: transition.contentReady
                subItemCount: 4
                actionHints: [
                    { action: "I.ActionOption.L", labelKey: "hints.cycle", fallback: "Cycle" },
                    { action: "I.ActionOption.R", labelKey: "hints.cycle", fallback: "Cycle" },
                    { action: "I.Accept", labelKey: "hints.accept", fallback: "Accept" }
                ]
                onActivated: index => modal.invoke(index)
                onDpadUnhandled: direction => {
                    if (direction === "up" || direction === "left")
                        zone.cycleSubItem(-1)
                    else if (direction === "down" || direction === "right")
                        zone.cycleSubItem(1)
                }

                ControlStrip {
                    id: strip
                    width: parent.width
                    vertical: true
                    styleTokens: modal.styleTokens
                    motionTokens: modal.motionTokens
                    iconsPadManager: modal.iconsPadManager
                    focusedIndex: zone.currentSubIndex
                    interactive: modal.isOpen && transition.contentReady
                    entries: [
                        { label: modal.entry?.favorite === true ? modal.tr("captures.unfavorite", "Remove favorite") : modal.tr("captures.favorite_add", "Mark favorite"), glyph: "", disabled: !modal.connected },
                        { label: modal.tr("captures.album", "Album") + ": " + ((modal.entry?.album ?? "") !== "" ? modal.entry.album : modal.tr("captures.album_none", "None")), glyph: "", disabled: !modal.connected },
                        { label: modal.tr("captures.share_disabled", "Share (unavailable)"), glyph: "", disabled: true },
                        { label: modal.tr("captures.delete", "Delete"), glyph: "", disabled: !modal.connected || modal.entry?.localExists === false }
                    ]
                    onInvoked: index => modal.invoke(index)
                }
            }
        }
    }
}
