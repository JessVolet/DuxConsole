pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Widgets
import "../../components/primitives/buttons"
import "../../components/primitives/surfaces"
import "../../components/primitives/text"
import "../../core/interaction"

// Mini modal menu for adjusting a selected Settings option (selector choices
// or slider value) using TransformSurface, matching DuxConsole's modal pattern.
Item {
    id: modal

    property Item sourceItem: null
    property var itemData: null
    property var layerManager: null
    property var navigationManager: null
    property var iconsPadManager: null
    property var styleTokens: null
    property var motionTokens: null
    property var i18n: null
    property string layerName: "settings-option"

    readonly property bool isOpen: layerManager ? layerManager.isLayerActive(layerName) : false
    readonly property bool transformActive: isOpen || transition.progress > 0
    readonly property real targetWidth: Math.min(460, Math.max(300, modal.width - 48))

    readonly property string itemId: String(itemData?.id || "")
    readonly property string itemType: String(itemData?.type || "")
    readonly property string itemLabel: String(itemData?.label || "")
    readonly property string itemSubtitle: String(itemData?.subtitle || "")
    readonly property var optionsList: Array.isArray(itemData?.options) ? itemData.options : []
    readonly property var currentOptionValue: itemData?.currentValue
    readonly property real minValue: Number(itemData?.min ?? 0)
    readonly property real maxValue: Number(itemData?.max ?? 100)
    readonly property real stepValue: Number(itemData?.step ?? 1)

    property real localValue: 0

    signal choicePicked(string itemId, var chosenValue)
    signal sliderChanged(string itemId, real nextValue)

    function tr(key, fallback) {
        return i18n ? i18n.t(key, fallback) : fallback
    }

    function _syncLocalValue() {
        localValue = Number(itemData?.value ?? minValue)
    }

    function _formatValue(val) {
        if (itemData && typeof itemData.formatValue === "function")
            return itemData.formatValue(val)
        if (itemId === "autosleep_minutes")
            return `${Math.round(val)} min`
        if (itemId === "cap_replay_sec")
            return `${Math.round(val)} s`
        if (itemId === "ui_anim_speed")
            return `${Number(val).toFixed(2)}×`
        if (itemId === "ui_scrim" || itemId === "ui_card_opacity" || itemId === "ui_scale")
            return `${Math.round(val * 100)}%`
        return String(val)
    }

    function _stepSlider(delta) {
        const raw = localValue + delta * stepValue
        const snapped = Math.round(raw / stepValue) * stepValue
        const clamped = Math.max(minValue, Math.min(maxValue, Number(snapped.toFixed(4))))
        if (clamped !== localValue) {
            localValue = clamped
            sliderChanged(itemId, clamped)
        }
    }

    function _applyPointer(px, trackWidth) {
        if (trackWidth <= 0)
            return
        const r = Math.max(0, Math.min(1, px / trackWidth))
        const raw = minValue + r * (maxValue - minValue)
        const snapped = Math.round(raw / stepValue) * stepValue
        const clamped = Math.max(minValue, Math.min(maxValue, Number(snapped.toFixed(4))))
        if (clamped !== localValue) {
            localValue = clamped
            sliderChanged(itemId, clamped)
        }
    }

    function ensureModalFocus() {
        if (isOpen && transition.contentReady)
            navigationManager?.ensureFocus(layerName)
    }

    anchors.fill: parent
    visible: transformActive
    z: 160

    onItemDataChanged: _syncLocalValue()
    onIsOpenChanged: {
        if (isOpen)
            _syncLocalValue()
    }
    onVisibleChanged: {
        if (visible)
            Qt.callLater(modal.ensureModalFocus)
    }

    Connections {
        target: transition
        function onContentReadyChanged() {
            if (transition.contentReady)
                Qt.callLater(modal.ensureModalFocus)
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
            Math.min(Math.max(200, modal.height - 48), content.implicitHeight + transition.contentPadding * 2)
        )

        Column {
            id: content
            width: parent ? parent.width : (modal.targetWidth - transition.contentPadding * 2)
            spacing: Theme.spacingM

            Column {
                width: parent.width
                spacing: 2

                StyledText {
                    width: parent.width
                    text: modal.itemLabel
                    font.pixelSize: Theme.fontSizeLarge
                    font.weight: Font.Bold
                    color: modal.styleTokens ? modal.styleTokens.m3OnSurface : Theme.onSurface
                    elide: Text.ElideRight
                }

                StyledText {
                    visible: modal.itemSubtitle !== ""
                    width: parent.width
                    text: modal.itemSubtitle
                    font.pixelSize: Theme.fontSizeSmall
                    color: modal.styleTokens ? modal.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
                    wrapMode: Text.WordWrap
                }
            }

            // Selector choices
            Column {
                visible: modal.itemType === "selector"
                width: parent.width
                spacing: Theme.spacingS

                Repeater {
                    model: modal.itemType === "selector" ? modal.optionsList : []

                    FocusZone {
                        id: choiceZone

                        required property int index
                        required property var modelData

                        readonly property bool isSelected: String(modelData) === String(modal.currentOptionValue)

                        width: parent.width
                        height: 46
                        layerManager: modal.layerManager
                        navigationManager: modal.navigationManager
                        layerName: modal.layerName
                        defaultFocus: isSelected || index === 0
                        showFocusRing: false
                        onActivated: {
                            modal.choicePicked(modal.itemId, modelData)
                            modal.layerManager?.pop()
                        }

                        ActionButton {
                            anchors.fill: parent
                            skewAngle: 0
                            radius: Theme.cornerRadius
                            label: String(choiceZone.modelData).toUpperCase()
                            selected: choiceZone.isSelected
                            focused: choiceZone.active
                            styleTokens: modal.styleTokens
                            motionTokens: modal.motionTokens
                            iconsPadManager: modal.iconsPadManager

                            TapHandler {
                                enabled: modal.isOpen
                                onTapped: {
                                    choiceZone.requestZoneFocus()
                                    modal.choicePicked(modal.itemId, choiceZone.modelData)
                                    modal.layerManager?.pop()
                                }
                            }
                        }
                    }
                }
            }

            // Slider adjustment
            Column {
                visible: modal.itemType === "slider"
                width: parent.width
                spacing: Theme.spacingM

                StyledText {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: modal._formatValue(modal.localValue)
                    font.pixelSize: Theme.fontSizeXLarge
                    font.weight: Font.Bold
                    color: modal.styleTokens ? modal.styleTokens.m3Primary : Theme.primary
                }

                Item {
                    id: sliderBar
                    width: parent.width
                    height: 32

                    readonly property real ratio: modal.maxValue > modal.minValue
                        ? Math.max(0, Math.min(1, (modal.localValue - modal.minValue) / (modal.maxValue - modal.minValue)))
                        : 0

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        height: 10
                        radius: 5
                        color: modal.styleTokens ? modal.styleTokens.m3OutlineVariant : Theme.outlineVariant

                        Rectangle {
                            width: Math.max(10, parent.width * sliderBar.ratio)
                            height: parent.height
                            radius: 5
                            color: modal.styleTokens ? modal.styleTokens.m3Primary : Theme.primary
                        }
                    }

                    Rectangle {
                        width: 22
                        height: 22
                        radius: 11
                        anchors.verticalCenter: parent.verticalCenter
                        x: Math.max(0, Math.min(parent.width - width, sliderBar.ratio * parent.width - width / 2))
                        color: modal.styleTokens ? modal.styleTokens.m3Primary : Theme.primary
                        border.color: modal.styleTokens ? modal.styleTokens.m3OnPrimary : Theme.onPrimary
                        border.width: 2
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: modal.isOpen
                        onPressed: mouse => modal._applyPointer(mouse.x, sliderBar.width)
                        onPositionChanged: mouse => {
                            if (pressed)
                                modal._applyPointer(mouse.x, sliderBar.width)
                        }
                    }
                }

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: Theme.spacingM

                    FocusZone {
                        id: minusZone
                        width: 90
                        height: 44
                        layerManager: modal.layerManager
                        navigationManager: modal.navigationManager
                        layerName: modal.layerName
                        navRight: plusZone
                        showFocusRing: false
                        onActivated: modal._stepSlider(-1)

                        ActionButton {
                            anchors.fill: parent
                            skewAngle: 0
                            radius: Theme.cornerRadius
                            label: "−"
                            focused: minusZone.active
                            styleTokens: modal.styleTokens
                            motionTokens: modal.motionTokens

                            TapHandler {
                                enabled: modal.isOpen
                                onTapped: {
                                    minusZone.requestZoneFocus()
                                    modal._stepSlider(-1)
                                }
                            }
                        }
                    }

                    FocusZone {
                        id: plusZone
                        width: 90
                        height: 44
                        layerManager: modal.layerManager
                        navigationManager: modal.navigationManager
                        layerName: modal.layerName
                        defaultFocus: true
                        navLeft: minusZone
                        navRight: doneZone
                        showFocusRing: false
                        onActivated: modal._stepSlider(1)

                        ActionButton {
                            anchors.fill: parent
                            skewAngle: 0
                            radius: Theme.cornerRadius
                            label: "+"
                            focused: plusZone.active
                            styleTokens: modal.styleTokens
                            motionTokens: modal.motionTokens

                            TapHandler {
                                enabled: modal.isOpen
                                onTapped: {
                                    plusZone.requestZoneFocus()
                                    modal._stepSlider(1)
                                }
                            }
                        }
                    }

                    FocusZone {
                        id: doneZone
                        width: 120
                        height: 44
                        layerManager: modal.layerManager
                        navigationManager: modal.navigationManager
                        layerName: modal.layerName
                        navLeft: plusZone
                        showFocusRing: false
                        onActivated: modal.layerManager?.pop()

                        ActionButton {
                            anchors.fill: parent
                            skewAngle: 0
                            radius: Theme.cornerRadius
                            label: modal.tr("hints.accept", "Accept")
                            selected: true
                            focused: doneZone.active
                            styleTokens: modal.styleTokens
                            motionTokens: modal.motionTokens

                            TapHandler {
                                enabled: modal.isOpen
                                onTapped: modal.layerManager?.pop()
                            }
                        }
                    }
                }
            }
        }
    }
}
