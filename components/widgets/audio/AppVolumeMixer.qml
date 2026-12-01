pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Widgets
import "../../../core/interaction"

// Horizontal application mixer for the Sound screen. LT/RT cycles the selected
// app; the right stick and R3 still control the focused target in AudioControls.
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
    readonly property alias selectedItem: strip.currentItem

    signal activationRequested(string key)
    signal optionsRequested(string key, Item source)

    implicitHeight: 220

    function tr(key, fallback) {
        return i18n ? i18n.t(key, fallback) : fallback
    }

    function sync() {
        if (!model.some(target => target.key === selectedKey))
            selectedKey = (model.find(target => target.active) ?? model[0])?.key ?? ""
        const index = model.findIndex(target => target.key === selectedKey)
        if (index >= 0 && zone.currentSubIndex !== index)
            zone.currentSubIndex = index
        if (index >= 0)
            Qt.callLater(() => strip.positionViewAtIndex(index, ListView.Contain))
    }

    onModelChanged: sync()
    onSelectedKeyChanged: sync()
    Component.onCompleted: sync()

    Row {
        id: heading
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Theme.spacingM

        StyledText {
            width: Math.max(0, parent.width - hint.width - Theme.spacingM)
            text: widget.selectedTarget?.title ?? widget.tr("audio.apps", "Application volume")
            font.pixelSize: Theme.fontSizeLarge
            font.weight: Font.Bold
            color: widget.styleTokens ? widget.styleTokens.m3OnSurface : Theme.onSurface
            elide: Text.ElideRight
            maximumLineCount: 1
        }

        StyledText {
            id: hint
            anchors.verticalCenter: parent.verticalCenter
            text: widget.tr("audio.knob_hint", "Right stick: volume · R3: mute")
            font.pixelSize: Theme.fontSizeSmall
            color: widget.styleTokens ? widget.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
        }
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
            { action: "I.PressStick.R", labelKey: "audio.mute", fallback: "Mute" },
            { action: "I.Options", labelKey: "audio.options", fallback: "Device options" }
        ] : []
        onSubItemCycled: index => { widget.selectedKey = widget.model[index]?.key ?? "" }
        onOptionsTriggered: {
            if (widget.selectedTarget?.hasOptions)
                widget.optionsRequested(widget.selectedKey, widget.selectedItem)
        }

        ListView {
            id: strip
            anchors.fill: parent
            orientation: ListView.Horizontal
            clip: true
            interactive: false
            spacing: Theme.spacingS
            model: widget.model
            currentIndex: widget.selectedIndex

            delegate: AudioAppCard {
                id: appCard

                required property int index
                required property var modelData

                readonly property bool isSelected: widget.selectedKey === (modelData?.key ?? "")

                width: Math.max(104, Math.min(132,
                    (strip.width - Theme.spacingS * 3) / 4))
                height: Math.min(strip.height, 112)
                itemData: modelData
                selected: isSelected
                focused: zone.active && isSelected
                styleTokens: widget.styleTokens
                motionTokens: widget.motionTokens
                iconsPadManager: widget.iconsPadManager
                i18n: widget.i18n

                TapHandler {
                    onTapped: {
                        if (!zone.requestZoneFocus())
                            return
                        widget.selectedKey = appCard.modelData?.key ?? ""
                        zone.currentSubIndex = appCard.index
                    }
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
