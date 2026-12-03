pragma ComponentBehavior: Bound
import QtQuick
import qs.Common
import qs.Widgets
import ".."
import "../../../core/interaction"
import "../../primitives/text"

// Horizontal application-volume carousel for Sound, built on the shared
// CarouselView. One selection authority: selectedKey mirrors the carousel
// index with guarded writes, so external selection, cycling and model
// updates keep the public key, the visual index and the knob target in sync.
Item {
    id: widget

    property var audioService: null
    property var model: audioService?.applications ?? []
    property string selectedKey: ""
    property string zoneId: "audio-app-mixer"
    property string layerName: "dashboard"
    property bool defaultFocus: false
    property var layerManager: null
    property var navigationManager: null
    property var styleTokens: null
    property var motionTokens: null
    property var i18n: null
    property var iconsPadManager: null

    readonly property var selectedTarget: model.find(target => target.key === selectedKey) ?? null
    readonly property int selectedIndex: model.findIndex(target => target.key === selectedKey)
    readonly property alias focusZone: zone
    readonly property var selectedItem: carousel.selectedItem

    implicitHeight: heading.implicitHeight + Theme.spacingS + carousel.implicitHeight

    function tr(key, fallback) {
        return i18n ? i18n.t(key, fallback) : fallback
    }

    ListModel {
        id: listModel
    }

    function _syncListModel() {
        const items = Array.isArray(widget.model) ? widget.model : []
        const sameKeys = listModel.count === items.length
            && items.every((item, i) => listModel.get(i).key === item.key)
        if (sameKeys) {
            for (let i = 0; i < items.length; i++) {
                const item = items[i]
                const row = listModel.get(i)
                if (row.volume !== item.volume)
                    listModel.setProperty(i, "volume", item.volume)
                if (row.muted !== item.muted)
                    listModel.setProperty(i, "muted", item.muted)
                if (row.title !== item.title)
                    listModel.setProperty(i, "title", item.title)
                if (row.appId !== item.appId)
                    listModel.setProperty(i, "appId", item.appId)
            }
            return
        }
        listModel.clear()
        for (let i = 0; i < items.length; i++) {
            const item = items[i]
            listModel.append({
                key: String(item.key ?? ""),
                title: String(item.title ?? ""),
                appId: String(item.appId ?? ""),
                volume: Number(item.volume ?? 0),
                muted: item.muted === true
            })
        }
    }

    function sync() {
        _syncListModel()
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
        title: widget.tr("audio.apps", "Application volume")
        subtitle: widget.selectedTarget?.title ?? widget.tr("audio.empty", "No audio targets")
        badgeText: widget.model.length > 0 ? String(widget.model.length) : ""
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
        layerName: widget.layerName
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
            model: listModel
            singleItemData: widget.model.length === 1 ? widget.model[0] : null
            currentIndex: Math.max(0, widget.selectedIndex)
            focused: zone.active
            motionTokens: widget.motionTokens
            maxVisibleItems: 5
            alignLeft: true
            cardWidth: 150
            cardHeight: 168
            selectedWidth: 190
            selectedHeight: 196
            spacing: Theme.spacingM

            delegate: AudioAppTile {
                i18n: widget.i18n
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
        text: widget.tr("audio.empty", "No audio targets")
        font.pixelSize: Theme.fontSizeMedium
        color: widget.styleTokens ? widget.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
    }
}
