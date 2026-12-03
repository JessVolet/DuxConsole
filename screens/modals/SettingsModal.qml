pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Widgets
import "../../components/primitives/buttons"
import "../../components/primitives/surfaces"
import "../../components/primitives/text"
import "../../core/interaction"

// Reusable category modal for SettingsScreen. Renders a diffed ListModel of
// selector, stepper, toggle, action and info rows inside its own LayerManager
// layer ("settings-modal"), keeping the underlying 2x2 grid inert.
Item {
    id: modal

    property Item sourceItem: null
    property string categoryId: ""
    property string categoryTitle: ""
    property string categorySubtitle: ""
    property var items: []
    property bool restartRequired: false
    property var restartFields: []
    property var layerManager: null
    property var navigationManager: null
    property var iconsPadManager: null
    property var styleTokens: null
    property var motionTokens: null
    property var i18n: null
    property string layerName: "settings-modal"

    readonly property bool isOpen: layerManager ? layerManager.isLayerActive(layerName) : false
    readonly property bool transformActive: isOpen || transition.progress > 0
    readonly property real targetWidth: Math.min(760, Math.max(380, modal.width - 64))
    readonly property real targetHeight: Math.min(
        Math.max(260, modal.height - 64),
        headerCol.implicitHeight
            + (restartBanner.visible ? restartBanner.implicitHeight + Theme.spacingM : 0)
            + Math.min(460, Math.max(120, listModel.count * 72))
            + Theme.spacingM * 2
            + transition.contentPadding * 2
    )

    property int currentIndex: 0
    property string _lastCategoryId: ""
    property var _sourceItems: []

    signal selectorStepped(string itemId, int delta, var itemData)
    signal stepperChanged(string itemId, real nextValue, var itemData)
    signal toggleFlipped(string itemId, bool nextChecked, var itemData)
    signal actionTriggered(string itemId, var itemData)

    function tr(key, fallback) {
        return i18n ? i18n.t(key, fallback) : fallback
    }

    function _toModelRow(item) {
        return {
            itemId: String(item.id || ""),
            rowType: String(item.rowType || "info"),
            label: String(item.label || ""),
            subtitle: String(item.subtitle || ""),
            valueText: String(item.valueText || ""),
            actionLabel: String(item.actionLabel || ""),
            feedbackText: String(item.feedbackText || ""),
            checked: Boolean(item.checked),
            numericValue: Number(item.value ?? 0),
            minValue: Number(item.min ?? 0),
            maxValue: Number(item.max ?? 100),
            stepValue: Number(item.step ?? 1),
            itemEnabled: item.enabled !== false,
            statusColor: String(item.statusColor || "")
        }
    }

    function _syncListModel() {
        const next = Array.isArray(items) ? items : []
        _sourceItems = next

        let structureChanged = (_lastCategoryId !== categoryId) || (listModel.count !== next.length)
        if (!structureChanged) {
            for (let i = 0; i < next.length; i++) {
                if (listModel.get(i).itemId !== String(next[i].id || "")) {
                    structureChanged = true
                    break
                }
            }
        }

        if (structureChanged) {
            listModel.clear()
            for (let i = 0; i < next.length; i++)
                listModel.append(_toModelRow(next[i]))
            const changedCat = (_lastCategoryId !== categoryId)
            _lastCategoryId = categoryId
            if (next.length === 0)
                currentIndex = 0
            else if (changedCat || currentIndex >= next.length)
                currentIndex = 0
            return
        }

        for (let i = 0; i < next.length; i++) {
            const row = _toModelRow(next[i])
            const existing = listModel.get(i)
            for (const key in row) {
                if (existing[key] !== row[key])
                    listModel.setProperty(i, key, row[key])
            }
        }
    }

    function _currentItem() {
        if (currentIndex < 0 || currentIndex >= _sourceItems.length)
            return null
        return _sourceItems[currentIndex]
    }

    function _revealCurrent() {
        if (listView.count > 0 && currentIndex >= 0 && currentIndex < listView.count)
            listView.positionViewAtIndex(currentIndex, ListView.Contain)
    }

    function _stepNumeric(item, delta) {
        const min = Number(item.min ?? 0)
        const max = Number(item.max ?? 100)
        const step = Number(item.step ?? 1)
        const raw = Number(item.value ?? min) + delta * step
        const snapped = Math.round(raw / step) * step
        const clamped = Math.max(min, Math.min(max, Number(snapped.toFixed(4))))
        if (clamped !== Number(item.value ?? min))
            stepperChanged(String(item.id || ""), clamped, item)
    }

    function _modifyActiveRow(delta) {
        const item = _currentItem()
        if (!item || item.enabled === false)
            return false
        if (item.rowType === "selector") {
            selectorStepped(String(item.id || ""), delta, item)
            return true
        }
        if (item.rowType === "stepper") {
            _stepNumeric(item, delta)
            return true
        }
        if (item.rowType === "toggle") {
            toggleFlipped(String(item.id || ""), !Boolean(item.checked), item)
            return true
        }
        return false
    }

    function _activateActiveRow() {
        const item = _currentItem()
        if (!item || item.enabled === false)
            return
        if (item.rowType === "selector")
            selectorStepped(String(item.id || ""), 1, item)
        else if (item.rowType === "toggle")
            toggleFlipped(String(item.id || ""), !Boolean(item.checked), item)
        else if (item.rowType === "action")
            actionTriggered(String(item.id || ""), item)
    }

    function ensureModalFocus() {
        if (isOpen && transition.contentReady)
            navigationManager?.ensureFocus(layerName)
    }

    anchors.fill: parent
    visible: transformActive
    z: 160

    onCategoryIdChanged: {
        currentIndex = 0
        _syncListModel()
        _revealCurrent()
    }
    onItemsChanged: _syncListModel()
    Component.onCompleted: _syncListModel()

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

        Rectangle {
            anchors.fill: parent
            radius: Theme.cornerRadius
            color: modal.styleTokens ? modal.styleTokens.scrimColor(1.2) : Qt.rgba(0, 0, 0, 0.72)
            opacity: modal.isOpen ? 1.0 : 0.0

            Behavior on opacity {
                enabled: modal.motionTokens ? modal.motionTokens.fadeInDuration > 0 : true
                NumberAnimation {
                    duration: modal.motionTokens ? modal.motionTokens.fadeInDuration : 160
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    ListModel {
        id: listModel
    }

    TransformSurface {
        id: transition
        sourceItem: modal.sourceItem
        expanded: modal.isOpen
        motionTokens: modal.motionTokens
        styleTokens: modal.styleTokens
        shape: "rounded"
        expandedSize: Qt.size(modal.targetWidth, modal.targetHeight)
        explicitTargetRect: Qt.rect(
            Math.max(24, (modal.width - modal.targetWidth) / 2),
            Math.max(24, (modal.height - modal.targetHeight) / 2),
            modal.targetWidth,
            modal.targetHeight
        )

        Column {
            id: content
            width: parent ? parent.width : (modal.targetWidth - transition.contentPadding * 2)
            spacing: Theme.spacingM
            opacity: transition.contentOpacity

            SectionTitle {
                id: headerCol
                width: parent.width
                title: modal.categoryTitle
                subtitle: modal.categorySubtitle
                titleSize: Theme.fontSizeXLarge
                styleTokens: modal.styleTokens
            }

            StyledRect {
                id: restartBanner
                visible: modal.restartRequired
                width: parent.width
                implicitHeight: restartText.implicitHeight + Theme.spacingM * 2
                radius: Theme.cornerRadius
                color: modal.styleTokens ? modal.styleTokens.m3SurfaceHighest : Theme.surfaceContainerHighest
                border.color: modal.styleTokens ? modal.styleTokens.errorColor : Theme.error
                border.width: 1

                StyledText {
                    id: restartText
                    anchors.fill: parent
                    anchors.margins: Theme.spacingM
                    wrapMode: Text.WordWrap
                    font.pixelSize: Theme.fontSizeSmall
                    color: modal.styleTokens ? modal.styleTokens.m3OnSurface : Theme.onSurface
                    text: {
                        const fields = Array.isArray(modal.restartFields) && modal.restartFields.length > 0
                            ? " (" + modal.restartFields.join(", ") + ")"
                            : ""
                        return modal.tr("settings.restart_required", "Daemon restart required to apply changes") + fields
                    }
                }
            }

            FocusZone {
                id: listZone

                readonly property string activeRowType: (modal.currentIndex >= 0 && modal.currentIndex < listModel.count)
                    ? listModel.get(modal.currentIndex).rowType
                    : "info"

                width: parent.width
                height: Math.min(460, Math.max(120, listModel.count * 72))
                zoneId: "settings-modal-list"
                layerName: modal.layerName
                layerManager: modal.layerManager
                navigationManager: modal.navigationManager
                defaultFocus: true
                showFocusRing: false
                enabled: transition.contentReady
                subItemCount: 3
                currentSubIndex: 1
                wrapSubItems: true

                actionHints: {
                    if (activeRowType === "selector" || activeRowType === "stepper") {
                        return [
                            { action: "I.Dpad.Left", labelKey: "hints.cycle", fallback: "Adjust" },
                            { action: "I.ActionOption.L", labelKey: "hints.cycle", fallback: "Prev" },
                            { action: "I.ActionOption.R", labelKey: "hints.cycle", fallback: "Next" },
                            { action: "I.Refuse", labelKey: "hints.back", fallback: "Back" }
                        ]
                    }
                    if (activeRowType === "toggle" || activeRowType === "action") {
                        return [
                            { action: "I.Accept", labelKey: "hints.accept", fallback: "Toggle / Run" },
                            { action: "I.Refuse", labelKey: "hints.back", fallback: "Back" }
                        ]
                    }
                    return [
                        { action: "I.Refuse", labelKey: "hints.back", fallback: "Back" }
                    ]
                }

                onActivated: modal._activateActiveRow()
                onSubItemCycled: (_, delta) => {
                    currentSubIndex = 1
                    modal._modifyActiveRow(delta)
                }
                onDpadUnhandled: direction => {
                    if (direction === "up") {
                        if (modal.currentIndex > 0) {
                            modal.currentIndex--
                            modal._revealCurrent()
                        }
                    } else if (direction === "down") {
                        if (modal.currentIndex < listModel.count - 1) {
                            modal.currentIndex++
                            modal._revealCurrent()
                        }
                    } else if (direction === "left") {
                        modal._modifyActiveRow(-1)
                    } else if (direction === "right") {
                        modal._modifyActiveRow(1)
                    }
                }

                ListView {
                    id: listView
                    anchors.fill: parent
                    clip: true
                    spacing: Theme.spacingS
                    model: listModel
                    boundsBehavior: Flickable.StopAtBounds
                    interactive: true

                    delegate: StyledRect {
                        id: rowCard

                        required property int index
                        required property string itemId
                        required property string rowType
                        required property string label
                        required property string subtitle
                        required property string valueText
                        required property string actionLabel
                        required property string feedbackText
                        required property bool checked
                        required property real numericValue
                        required property real minValue
                        required property real maxValue
                        required property real stepValue
                        required property bool itemEnabled
                        required property string statusColor

                        readonly property bool focused: listZone.active && modal.currentIndex === index
                        readonly property var rawItem: (index >= 0 && index < modal._sourceItems.length)
                            ? modal._sourceItems[index]
                            : ({ id: itemId, rowType: rowType })

                        width: listView.width
                        height: (subtitle !== "" || feedbackText !== "") ? 74 : 60
                        radius: Theme.cornerRadius
                        opacity: itemEnabled ? 1.0 : 0.55
                        color: focused
                            ? (modal.styleTokens ? modal.styleTokens.m3SurfaceHighest : Theme.surfaceContainerHighest)
                            : (rowHover.hovered
                                ? (modal.styleTokens ? modal.styleTokens.m3SurfaceHigh : Theme.surfaceContainerHigh)
                                : (modal.styleTokens ? modal.styleTokens.m3SurfaceContainer : Theme.surfaceContainer))
                        border.color: focused
                            ? (modal.styleTokens ? modal.styleTokens.m3Primary : Theme.primary)
                            : (modal.styleTokens ? modal.styleTokens.m3OutlineVariant : Theme.outlineVariant)
                        border.width: focused ? 2 : 1

                        HoverHandler {
                            id: rowHover
                            enabled: modal.isOpen && rowCard.itemEnabled
                            onHoveredChanged: {
                                if (hovered && modal.currentIndex !== rowCard.index)
                                    modal.currentIndex = rowCard.index
                            }
                        }

                        TapHandler {
                            enabled: modal.isOpen && rowCard.itemEnabled
                            onTapped: {
                                listZone.requestZoneFocus()
                                modal.currentIndex = rowCard.index
                                if (rowCard.rowType === "selector")
                                    modal.selectorStepped(rowCard.itemId, 1, rowCard.rawItem)
                                else if (rowCard.rowType === "toggle")
                                    modal.toggleFlipped(rowCard.itemId, !rowCard.checked, rowCard.rawItem)
                                else if (rowCard.rowType === "action")
                                    modal.actionTriggered(rowCard.itemId, rowCard.rawItem)
                            }
                        }

                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: Theme.spacingL
                            anchors.rightMargin: Theme.spacingL
                            spacing: Theme.spacingM

                            Column {
                                width: Math.max(160, parent.width - controlArea.width - Theme.spacingM)
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 2

                                StyledText {
                                    width: parent.width
                                    text: rowCard.label
                                    font.pixelSize: Theme.fontSizeMedium
                                    font.weight: Font.DemiBold
                                    color: modal.styleTokens ? modal.styleTokens.m3OnSurface : Theme.onSurface
                                    elide: Text.ElideRight
                                }

                                StyledText {
                                    visible: rowCard.feedbackText !== "" || rowCard.subtitle !== ""
                                    width: parent.width
                                    text: rowCard.feedbackText !== "" ? rowCard.feedbackText : rowCard.subtitle
                                    font.pixelSize: Theme.fontSizeSmall
                                    color: rowCard.feedbackText !== ""
                                        ? (modal.styleTokens ? modal.styleTokens.m3Primary : Theme.primary)
                                        : (modal.styleTokens ? modal.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant)
                                    elide: Text.ElideRight
                                }
                            }

                            Item {
                                id: controlArea
                                width: 250
                                height: parent.height
                                anchors.verticalCenter: parent.verticalCenter

                                // 1) selector
                                Row {
                                    visible: rowCard.rowType === "selector"
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: Theme.spacingXS

                                    ActionPill {
                                        width: 36
                                        height: 36
                                        text: "‹"
                                        styleTokens: modal.styleTokens
                                        enabled: modal.isOpen && rowCard.itemEnabled
                                        onClicked: {
                                            listZone.requestZoneFocus()
                                            modal.currentIndex = rowCard.index
                                            modal.selectorStepped(rowCard.itemId, -1, rowCard.rawItem)
                                        }
                                    }

                                    ActionPill {
                                        height: 36
                                        width: Math.max(100, Math.min(164, selMetrics.width + Theme.spacingL * 2))
                                        text: rowCard.valueText
                                        highlighted: rowCard.focused
                                        styleTokens: modal.styleTokens
                                        enabled: modal.isOpen && rowCard.itemEnabled
                                        onClicked: {
                                            listZone.requestZoneFocus()
                                            modal.currentIndex = rowCard.index
                                            modal.selectorStepped(rowCard.itemId, 1, rowCard.rawItem)
                                        }

                                        TextMetrics {
                                            id: selMetrics
                                            font.pixelSize: Theme.fontSizeMedium
                                            text: rowCard.valueText
                                        }
                                    }

                                    ActionPill {
                                        width: 36
                                        height: 36
                                        text: "›"
                                        styleTokens: modal.styleTokens
                                        enabled: modal.isOpen && rowCard.itemEnabled
                                        onClicked: {
                                            listZone.requestZoneFocus()
                                            modal.currentIndex = rowCard.index
                                            modal.selectorStepped(rowCard.itemId, 1, rowCard.rawItem)
                                        }
                                    }
                                }

                                // 2) stepper
                                Row {
                                    visible: rowCard.rowType === "stepper"
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: Theme.spacingS

                                    ActionPill {
                                        width: 36
                                        height: 36
                                        text: "−"
                                        styleTokens: modal.styleTokens
                                        enabled: modal.isOpen && rowCard.itemEnabled && rowCard.numericValue > rowCard.minValue
                                        onClicked: {
                                            listZone.requestZoneFocus()
                                            modal.currentIndex = rowCard.index
                                            modal._stepNumeric(rowCard.rawItem, -1)
                                        }
                                    }

                                    StyledText {
                                        width: 84
                                        anchors.verticalCenter: parent.verticalCenter
                                        horizontalAlignment: Text.AlignHCenter
                                        text: rowCard.valueText
                                        font.pixelSize: Theme.fontSizeMedium
                                        font.weight: Font.Bold
                                        color: modal.styleTokens ? modal.styleTokens.m3Primary : Theme.primary
                                    }

                                    ActionPill {
                                        width: 36
                                        height: 36
                                        text: "+"
                                        styleTokens: modal.styleTokens
                                        enabled: modal.isOpen && rowCard.itemEnabled && rowCard.numericValue < rowCard.maxValue
                                        onClicked: {
                                            listZone.requestZoneFocus()
                                            modal.currentIndex = rowCard.index
                                            modal._stepNumeric(rowCard.rawItem, 1)
                                        }
                                    }
                                }

                                // 3) toggle
                                ActionPill {
                                    visible: rowCard.rowType === "toggle"
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 96
                                    height: 36
                                    primary: rowCard.checked
                                    highlighted: rowCard.focused
                                    text: rowCard.checked
                                        ? modal.tr("settings.on", "On")
                                        : modal.tr("settings.off", "Off")
                                    styleTokens: modal.styleTokens
                                    enabled: modal.isOpen && rowCard.itemEnabled
                                    onClicked: {
                                        listZone.requestZoneFocus()
                                        modal.currentIndex = rowCard.index
                                        modal.toggleFlipped(rowCard.itemId, !rowCard.checked, rowCard.rawItem)
                                    }
                                }

                                // 4) action
                                ActionPill {
                                    visible: rowCard.rowType === "action"
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    primary: rowCard.focused
                                    highlighted: rowCard.focused
                                    text: rowCard.actionLabel !== "" ? rowCard.actionLabel : rowCard.valueText
                                    styleTokens: modal.styleTokens
                                    enabled: modal.isOpen && rowCard.itemEnabled
                                    onClicked: {
                                        listZone.requestZoneFocus()
                                        modal.currentIndex = rowCard.index
                                        modal.actionTriggered(rowCard.itemId, rowCard.rawItem)
                                    }
                                }

                                // 5) info
                                StyledText {
                                    visible: rowCard.rowType === "info"
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width
                                    horizontalAlignment: Text.AlignRight
                                    text: rowCard.valueText
                                    font.pixelSize: Theme.fontSizeMedium
                                    font.weight: Font.Medium
                                    color: rowCard.statusColor !== ""
                                        ? rowCard.statusColor
                                        : (modal.styleTokens ? modal.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant)
                                    elide: Text.ElideMiddle
                                }
                            }
                        }

                        Accessible.role: Accessible.ListItem
                        Accessible.name: rowCard.label + (rowCard.valueText !== "" ? " " + rowCard.valueText : "")
                        Accessible.focused: rowCard.focused
                        Accessible.ignored: !modal.isOpen
                    }
                }
            }
        }
    }
}
