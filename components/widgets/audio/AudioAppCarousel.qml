pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Widgets
import ".."
import "../../../core/interaction"
import "../../primitives/text"

// Horizontal application carousel for the Sound screen, built on the same
// CarouselView as Home. One selection authority: selectedKey mirrors the
// carousel index with guarded writes.
Item {
    id: widget

    property var audioService: null
    property var model: audioService?.applications ?? []
    property string selectedKey: ""
    property string zoneId: "audio-app-carousel"
    property bool defaultFocus: false
    property var layerManager: null
    property var navigationManager: null
    property var styleTokens: null
    property var motionTokens: null
    property var i18n: null
    property var iconsPadManager: null
    property bool screenActive: true

    readonly property var selectedTarget: model.find(target => target.key === selectedKey) ?? null
    readonly property int selectedIndex: model.findIndex(target => target.key === selectedKey)
    readonly property alias focusZone: zone
    readonly property var selectedItem: carousel.selectedItem

    implicitHeight: heading.implicitHeight + Theme.spacingS + carousel.implicitHeight

    function tr(key, fallback) {
        return i18n ? i18n.t(key, fallback) : fallback
    }

    function sync() {
        if (!model.some(target => target.key === selectedKey))
            selectedKey = (model.find(target => target.active) ?? model[0])?.key ?? ""
        const index = model.findIndex(target => target.key === selectedKey)
        if (index >= 0 && zone.currentSubIndex !== index)
            zone.currentSubIndex = index
    }

    onModelChanged: sync()
    onSelectedKeyChanged: sync()
    Component.onCompleted: sync()

    SectionTitle {
        id: heading
        width: widget.width
        title: widget.selectedTarget?.title ?? widget.tr("audio.apps", "Application volume")
        subtitle: widget.tr("audio.knob_hint", "Right stick: volume · R3: mute")
        titleSize: Theme.fontSizeLarge
        styleTokens: widget.styleTokens
    }

    FocusZone {
        id: zone
        anchors.top: heading.bottom
        anchors.topMargin: Theme.spacingS
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        zoneId: widget.zoneId
        layerName: "dashboard"
        layerManager: widget.layerManager
        navigationManager: widget.navigationManager
        defaultFocus: widget.defaultFocus
        subItemCount: widget.model.length
        showFocusRing: false
        actionHints: widget.model.length > 0 ? [
            { action: "I.ActionOption.L", labelKey: "hints.cycle", fallback: "Cycle" },
            { action: "I.ActionOption.R", labelKey: "hints.cycle", fallback: "Cycle" },
            { action: "I.PressStick.R", labelKey: "audio.mute", fallback: "Mute" }
        ] : []
        onSubItemCycled: index => { widget.selectedKey = widget.model[index]?.key ?? "" }

        CarouselView {
            id: carousel
            anchors.fill: parent
            model: widget.model
            currentIndex: widget.selectedIndex
            focused: zone.active
            motionTokens: widget.motionTokens
            maxVisibleItems: 6
            alignLeft: true
            cardWidth: 150
            cardHeight: 170
            selectedWidth: 190
            selectedHeight: 190
            spacing: Theme.spacingM

            delegate: AudioAppTile {
                styleTokens: widget.styleTokens
                motionTokens: widget.motionTokens
                iconsPadManager: widget.iconsPadManager
                onPicked: itemData => {
                    if (!zone.requestZoneFocus())
                        return
                    widget.selectedKey = itemData?.key ?? ""
                }
            }
        }
    }

    StyledText {
        anchors.centerIn: parent
        visible: widget.model.length === 0
        text: widget.tr("audio.empty", "No audio devices or applications")
        font.pixelSize: Theme.fontSizeMedium
        color: widget.styleTokens ? widget.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
    }
}
