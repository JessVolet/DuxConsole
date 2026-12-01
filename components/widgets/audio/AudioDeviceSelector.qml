pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets as DCommon
import "../../../core/interaction"
import "../../primitives/glyphs"

// Output/input device selector. The active device fills its pill; LT/RT moves
// the pending selection and A activates it. Y opens supported options.
Item {
    id: selector

    property var model: []
    property string selectedKey: ""
    property string zoneId: ""
    property string iconKind: "output"       // "output" | "input"
    property string sectionTitle: ""
    property string layerName: "dashboard"
    property bool defaultFocus: false
    property var layerManager: null
    property var navigationManager: null
    property var styleTokens: null
    property var motionTokens: null
    property var i18n: null
    property var iconsPadManager: null

    readonly property var activeTarget: model.find(target => target.active) ?? null
    readonly property var selectedTarget: model.find(target => target.key === selectedKey) ?? null
    readonly property int selectedIndex: model.findIndex(target => target.key === selectedKey)
    readonly property alias focusZone: zone
    readonly property alias selectedItem: strip.currentItem
    readonly property string headerTitle: activeTarget?.title ?? sectionTitle
    readonly property string headerValue: {
        if (!activeTarget)
            return ""
        if (activeTarget.muted)
            return tr("audio.muted", "Muted")
        return Math.round(Number(activeTarget.volume ?? 0) * 100) + "%"
    }
    readonly property string headerIcon: iconsPadManager
        && typeof iconsPadManager.resolveUiName === "function"
        ? iconsPadManager.resolveUiName(iconKind === "input" ? "sound_input" : "sound_output")
        : ""

    signal activationRequested(string key)
    signal optionsRequested(string key, Item source)

    implicitHeight: 132

    function tr(key, fallback) {
        return i18n ? i18n.t(key, fallback) : fallback
    }

    function shortLabel(title) {
        let value = String(title ?? "")
        for (const suffix of [" Analog Stereo", " Digital Stereo", " Sound Card",
                              " Surround", " Stereo", " Sink", " Source"]) {
            if (value.endsWith(suffix))
                value = value.slice(0, -suffix.length)
        }
        return value
    }

    function sync() {
        if (!model.some(target => target.key === selectedKey))
            selectedKey = (activeTarget ?? model[0])?.key ?? ""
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
        spacing: Theme.spacingS

        DCommon.DIcon {
            anchors.verticalCenter: parent.verticalCenter
            visible: selector.headerIcon !== ""
            name: selector.headerIcon
            size: 20
            color: selector.styleTokens ? selector.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
        }

        StyledText {
            width: Math.max(0, parent.width - 20 - value.width
                - (counter.visible ? counter.width : 0)
                - (optionsGlyph.visible ? optionsGlyph.width : 0) - Theme.spacingM * 4)
            text: selector.headerTitle
            font.pixelSize: Theme.fontSizeLarge
            font.weight: Font.Bold
            color: selector.styleTokens ? selector.styleTokens.m3OnSurface : Theme.onSurface
            elide: Text.ElideRight
            maximumLineCount: 1
        }

        StyledText {
            id: value
            anchors.verticalCenter: parent.verticalCenter
            text: selector.headerValue
            font.pixelSize: Theme.fontSizeMedium
            color: selector.styleTokens ? selector.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
        }

        StyledText {
            id: counter
            anchors.verticalCenter: parent.verticalCenter
            visible: selector.model.length > 3
            text: (selector.selectedIndex + 1) + "/" + selector.model.length
            font.pixelSize: Theme.fontSizeSmall
            color: selector.styleTokens ? selector.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
        }

        InputGlyph {
            id: optionsGlyph
            anchors.verticalCenter: parent.verticalCenter
            visible: selector.iconsPadManager !== null
            action: "I.Options"
            iconsPadManager: selector.iconsPadManager
            styleTokens: selector.styleTokens
            iconSize: 14
            keyHeight: 18
            badge: true
            badgeSize: 18
        }
    }

    FocusZone {
        id: zone
        anchors.top: heading.bottom
        anchors.topMargin: Theme.spacingM
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        zoneId: selector.zoneId
        layerName: selector.layerName
        layerManager: selector.layerManager
        navigationManager: selector.navigationManager
        defaultFocus: selector.defaultFocus
        subItemCount: selector.model.length
        showFocusRing: false
        actionHints: selector.model.length > 0 ? [
            { action: "I.Accept", labelKey: "audio.activate", fallback: "Activate" },
            { action: "I.Options", labelKey: "audio.options", fallback: "Device options" },
            { action: "I.ActionOption.L", labelKey: "hints.cycle", fallback: "Cycle" },
            { action: "I.ActionOption.R", labelKey: "hints.cycle", fallback: "Cycle" }
        ] : []
        onSubItemCycled: index => { selector.selectedKey = selector.model[index]?.key ?? "" }
        onActivated: {
            if (selector.selectedTarget)
                selector.activationRequested(selector.selectedKey)
        }
        onOptionsTriggered: {
            if (selector.selectedTarget?.hasOptions)
                selector.optionsRequested(selector.selectedKey, selector.selectedItem)
        }

        ListView {
            id: strip
            anchors.fill: parent
            orientation: ListView.Horizontal
            clip: true
            interactive: false
            spacing: Theme.spacingS
            model: selector.model
            currentIndex: selector.selectedIndex

            delegate: AudioDevicePill {
                id: devicePill

                required property int index
                required property var modelData

                readonly property bool isSelected: selector.selectedKey === (modelData?.key ?? "")

                width: Math.max(96, Math.min(implicitWidth,
                    (strip.width - Theme.spacingS * 2) / 2.8))
                height: 36
                text: selector.shortLabel(modelData?.title)
                active: modelData?.active === true
                focused: zone.active && isSelected
                styleTokens: selector.styleTokens

                TapHandler {
                    onTapped: {
                        if (!zone.requestZoneFocus())
                            return
                        selector.selectedKey = devicePill.modelData?.key ?? ""
                        zone.currentSubIndex = devicePill.index
                        zone.activate()
                    }
                }
            }
        }
    }

    StyledText {
        anchors.centerIn: parent
        visible: selector.model.length === 0
        text: selector.tr("audio.empty", "No audio devices or applications")
        font.pixelSize: Theme.fontSizeMedium
        color: selector.styleTokens ? selector.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
    }
}
