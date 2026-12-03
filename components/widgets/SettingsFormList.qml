pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Widgets
import "../../core/interaction"
import "../primitives/buttons"

// Virtualized, diffed ListModel form panel for Settings Option B.
// Supports toggle, slider, selector, action and info rows with direct D-pad
// left/right adjustment and full pointer/drag support.
FocusZone {
    id: zone

    property var items: []
    property string categoryId: ""
    property int currentIndex: 0
    property var styleTokens: null
    property var motionTokens: null
    property var iconsPadManager: null

    signal optionTriggered(string itemId, var itemData)
    signal optionOpened(string itemId, var itemData, Item sourceRow)
    signal sliderAdjusted(string itemId, real nextValue, var itemData)
    signal selectorStepped(string itemId, int delta, var itemData)

    readonly property int animMs: motionTokens ? motionTokens.duration(140) : 140
    readonly property int animCurve: motionTokens ? motionTokens.curveType("OutCubic") : Easing.OutCubic

    property string _lastCategoryId: ""
    property var _sourceItems: []

    showFocusRing: false
    subItemCount: 0
    enabled: true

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
            for (let i = 0; i < next.length; i++) {
                listModel.append(_toModelRow(next[i]))
            }
            _lastCategoryId = categoryId
            if (next.length === 0)
                currentIndex = 0
            else if (currentIndex >= next.length || _lastCategoryId !== categoryId)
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

    function _toModelRow(item) {
        return {
            itemId: String(item.id || ""),
            itemType: String(item.type || "info"),
            label: String(item.label || ""),
            subtitle: String(item.subtitle || ""),
            valueText: String(item.valueText || ""),
            actionLabel: String(item.actionLabel || ""),
            checked: Boolean(item.checked),
            numericValue: Number(item.value ?? 0),
            minValue: Number(item.min ?? 0),
            maxValue: Number(item.max ?? 100),
            stepValue: Number(item.step ?? 1),
            itemEnabled: item.enabled !== false,
            statusColor: String(item.statusColor || "")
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

    function _stepSlider(item, delta) {
        const min = Number(item.min ?? 0)
        const max = Number(item.max ?? 100)
        const step = Number(item.step ?? 1)
        const raw = Number(item.value ?? min) + delta * step
        const snapped = Math.round(raw / step) * step
        const clamped = Math.max(min, Math.min(max, Number(snapped.toFixed(4))))
        if (clamped !== Number(item.value ?? min))
            sliderAdjusted(String(item.id || ""), clamped, item)
    }

    function handleDpad(action) {
        if (listView.count === 0)
            return false

        if (action === "I.Dpad.Up") {
            if (currentIndex > 0) {
                currentIndex--
                _revealCurrent()
            }
            return true
        }
        if (action === "I.Dpad.Down") {
            if (currentIndex < listView.count - 1) {
                currentIndex++
                _revealCurrent()
            }
            return true
        }

        const item = _currentItem()
        if (!item || item.enabled === false)
            return action === "I.Dpad.Left" || action === "I.Dpad.Right" || action === "I.Accept"

        if (action === "I.Dpad.Left" || action === "I.Dpad.Right") {
            const delta = action === "I.Dpad.Right" ? 1 : -1
            if (item.type === "slider") {
                _stepSlider(item, delta)
                return true
            }
            if (item.type === "selector") {
                selectorStepped(String(item.id || ""), delta, item)
                return true
            }
            if (item.type === "toggle") {
                optionTriggered(String(item.id || ""), item)
                return true
            }
            return false
        }

        if (action === "I.Accept") {
            if (item.type === "toggle" || item.type === "action") {
                optionTriggered(String(item.id || ""), item)
                return true
            }
            if (item.type === "selector" || item.type === "slider") {
                optionOpened(String(item.id || ""), item, listView.currentItem)
                return true
            }
            return true
        }

        return false
    }

    onCategoryIdChanged: {
        currentIndex = 0
        _syncListModel()
        _revealCurrent()
    }

    onItemsChanged: _syncListModel()
    Component.onCompleted: _syncListModel()

    ListModel {
        id: listModel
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
            required property string itemType
            required property string label
            required property string subtitle
            required property string valueText
            required property string actionLabel
            required property bool checked
            required property real numericValue
            required property real minValue
            required property real maxValue
            required property real stepValue
            required property bool itemEnabled
            required property string statusColor

            readonly property bool focused: zone.active && zone.currentIndex === index
            readonly property var rawItem: (index >= 0 && index < zone._sourceItems.length)
                ? zone._sourceItems[index]
                : ({ id: itemId, type: itemType })

            width: listView.width
            height: subtitle !== "" ? 76 : 62
            radius: Theme.cornerRadius
            opacity: itemEnabled ? 1.0 : 0.55
            color: focused
                ? (zone.styleTokens ? zone.styleTokens.m3SurfaceHighest : Theme.surfaceContainerHighest)
                : (rowHover.hovered
                    ? (zone.styleTokens ? zone.styleTokens.m3SurfaceHigh : Theme.surfaceContainerHigh)
                    : (zone.styleTokens ? zone.styleTokens.cardColor(zone.styleTokens.cardOpacity) : Theme.surfaceContainer))
            border.color: focused
                ? (zone.styleTokens ? zone.styleTokens.m3Primary : Theme.primary)
                : (zone.styleTokens ? zone.styleTokens.m3OutlineVariant : Theme.outlineVariant)
            border.width: focused ? 2 : 1

            Behavior on border.color {
                enabled: zone.animMs > 0
                ColorAnimation { duration: zone.animMs; easing.type: zone.animCurve }
            }

            HoverHandler {
                id: rowHover
                enabled: !zone.inert && rowCard.itemEnabled
                onHoveredChanged: {
                    if (hovered && zone.currentIndex !== rowCard.index) {
                        zone.currentIndex = rowCard.index
                    }
                }
            }

            TapHandler {
                enabled: !zone.inert && rowCard.itemEnabled
                onTapped: {
                    zone.requestZoneFocus()
                    zone.currentIndex = rowCard.index
                    if (rowCard.itemType === "toggle" || rowCard.itemType === "action")
                        zone.optionTriggered(rowCard.itemId, rowCard.rawItem)
                    else if (rowCard.itemType === "selector" || rowCard.itemType === "slider")
                        zone.optionOpened(rowCard.itemId, rowCard.rawItem, rowCard)
                }
            }

            Row {
                anchors.fill: parent
                anchors.leftMargin: Theme.spacingL
                anchors.rightMargin: Theme.spacingL
                spacing: Theme.spacingL

                Column {
                    width: Math.max(200, parent.width - controlArea.width - Theme.spacingL)
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    StyledText {
                        width: parent.width
                        text: rowCard.label
                        font.pixelSize: Theme.fontSizeMedium
                        font.weight: Font.DemiBold
                        color: zone.styleTokens ? zone.styleTokens.m3OnSurface : Theme.onSurface
                        elide: Text.ElideRight
                    }

                    StyledText {
                        visible: rowCard.subtitle !== ""
                        width: parent.width
                        text: rowCard.subtitle
                        font.pixelSize: Theme.fontSizeSmall
                        color: zone.styleTokens ? zone.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
                        elide: Text.ElideRight
                    }
                }

                Item {
                    id: controlArea
                    width: 340
                    height: parent.height
                    anchors.verticalCenter: parent.verticalCenter

                    // 1) Toggle switch
                    Rectangle {
                        visible: rowCard.itemType === "toggle"
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: 56
                        height: 30
                        radius: 15
                        color: rowCard.checked
                            ? (zone.styleTokens ? zone.styleTokens.m3Primary : Theme.primary)
                            : (zone.styleTokens ? zone.styleTokens.m3SurfaceHighest : Theme.surfaceContainerHighest)
                        border.color: rowCard.checked
                            ? "transparent"
                            : (zone.styleTokens ? zone.styleTokens.m3OutlineVariant : Theme.outlineVariant)
                        border.width: rowCard.checked ? 0 : 1

                        Rectangle {
                            width: 22
                            height: 22
                            radius: 11
                            anchors.verticalCenter: parent.verticalCenter
                            x: rowCard.checked ? parent.width - width - 4 : 4
                            color: rowCard.checked
                                ? (zone.styleTokens ? zone.styleTokens.m3OnPrimary : Theme.onPrimary)
                                : (zone.styleTokens ? zone.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant)

                            Behavior on x {
                                enabled: zone.animMs > 0
                                NumberAnimation { duration: zone.animMs; easing.type: zone.animCurve }
                            }
                        }
                    }

                    // 2) Interactive Slider (D-pad Left/Right or pointer drag)
                    Row {
                        visible: rowCard.itemType === "slider"
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Theme.spacingM

                        Item {
                            id: sliderTrackWrap
                            width: 220
                            height: 32
                            anchors.verticalCenter: parent.verticalCenter

                            readonly property real ratio: rowCard.maxValue > rowCard.minValue
                                ? Math.max(0, Math.min(1, (rowCard.numericValue - rowCard.minValue) / (rowCard.maxValue - rowCard.minValue)))
                                : 0

                            function applyPointer(px) {
                                if (!rowCard.itemEnabled || zone.inert)
                                    return
                                zone.requestZoneFocus()
                                zone.currentIndex = rowCard.index
                                const r = Math.max(0, Math.min(1, px / width))
                                const raw = rowCard.minValue + r * (rowCard.maxValue - rowCard.minValue)
                                const snapped = Math.round(raw / rowCard.stepValue) * rowCard.stepValue
                                const clamped = Math.max(rowCard.minValue, Math.min(rowCard.maxValue, Number(snapped.toFixed(4))))
                                if (clamped !== rowCard.numericValue)
                                    zone.sliderAdjusted(rowCard.itemId, clamped, rowCard.rawItem)
                            }

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width
                                height: 8
                                radius: 4
                                color: zone.styleTokens ? zone.styleTokens.m3OutlineVariant : Theme.outlineVariant

                                Rectangle {
                                    width: Math.max(8, parent.width * sliderTrackWrap.ratio)
                                    height: parent.height
                                    radius: 4
                                    color: zone.styleTokens ? zone.styleTokens.m3Primary : Theme.primary
                                }
                            }

                            Rectangle {
                                width: 18
                                height: 18
                                radius: 9
                                anchors.verticalCenter: parent.verticalCenter
                                x: Math.max(0, Math.min(parent.width - width, sliderTrackWrap.ratio * parent.width - width / 2))
                                color: zone.styleTokens ? zone.styleTokens.m3Primary : Theme.primary
                                border.color: zone.styleTokens ? zone.styleTokens.m3OnPrimary : Theme.onPrimary
                                border.width: 2
                            }

                            MouseArea {
                                anchors.fill: parent
                                enabled: !zone.inert && rowCard.itemEnabled
                                onPressed: mouse => sliderTrackWrap.applyPointer(mouse.x)
                                onPositionChanged: mouse => {
                                    if (pressed)
                                        sliderTrackWrap.applyPointer(mouse.x)
                                }
                            }
                        }

                        StyledText {
                            width: 72
                            anchors.verticalCenter: parent.verticalCenter
                            horizontalAlignment: Text.AlignRight
                            text: rowCard.valueText
                            font.pixelSize: Theme.fontSizeMedium
                            font.weight: Font.DemiBold
                            color: zone.styleTokens ? zone.styleTokens.m3Primary : Theme.primary
                        }
                    }

                    // 3) Selector value pill (opens mini menu on tap / A, or steps on < / >)
                    Row {
                        visible: rowCard.itemType === "selector"
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Theme.spacingXS

                        ActionButton {
                            width: 34
                            height: 34
                            skewAngle: 0
                            radius: height / 2
                            label: "‹"
                            styleTokens: zone.styleTokens
                            motionTokens: zone.motionTokens
                            disabled: zone.inert || !rowCard.itemEnabled

                            TapHandler {
                                enabled: !zone.inert && rowCard.itemEnabled
                                onTapped: {
                                    zone.requestZoneFocus()
                                    zone.currentIndex = rowCard.index
                                    zone.selectorStepped(rowCard.itemId, -1, rowCard.rawItem)
                                }
                            }
                        }

                        ActionButton {
                            height: 34
                            width: Math.max(120, Math.min(200, selMetrics.width + Theme.spacingL * 2))
                            skewAngle: 0
                            radius: height / 2
                            label: rowCard.valueText
                            focused: rowCard.focused
                            styleTokens: zone.styleTokens
                            motionTokens: zone.motionTokens
                            disabled: zone.inert || !rowCard.itemEnabled

                            TapHandler {
                                enabled: !zone.inert && rowCard.itemEnabled
                                onTapped: {
                                    zone.requestZoneFocus()
                                    zone.currentIndex = rowCard.index
                                    zone.optionOpened(rowCard.itemId, rowCard.rawItem, rowCard)
                                }
                            }

                            TextMetrics {
                                id: selMetrics
                                font.pixelSize: Theme.fontSizeSmall
                                font.weight: Font.DemiBold
                                text: rowCard.valueText
                            }
                        }

                        ActionButton {
                            width: 34
                            height: 34
                            skewAngle: 0
                            radius: height / 2
                            label: "›"
                            styleTokens: zone.styleTokens
                            motionTokens: zone.motionTokens
                            disabled: zone.inert || !rowCard.itemEnabled

                            TapHandler {
                                enabled: !zone.inert && rowCard.itemEnabled
                                onTapped: {
                                    zone.requestZoneFocus()
                                    zone.currentIndex = rowCard.index
                                    zone.selectorStepped(rowCard.itemId, 1, rowCard.rawItem)
                                }
                            }
                        }
                    }

                    // 4) Action button
                    ActionButton {
                        visible: rowCard.itemType === "action"
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(110, actMetrics.width + Theme.spacingL * 2)
                        height: 36
                        skewAngle: 0
                        radius: height / 2
                        selected: rowCard.focused
                        focused: rowCard.focused
                        label: rowCard.actionLabel !== "" ? rowCard.actionLabel : rowCard.valueText
                        styleTokens: zone.styleTokens
                        motionTokens: zone.motionTokens
                        disabled: zone.inert || !rowCard.itemEnabled

                        TapHandler {
                            enabled: !zone.inert && rowCard.itemEnabled
                            onTapped: {
                                zone.requestZoneFocus()
                                zone.currentIndex = rowCard.index
                                zone.optionTriggered(rowCard.itemId, rowCard.rawItem)
                            }
                        }

                        TextMetrics {
                            id: actMetrics
                            font.pixelSize: Theme.fontSizeSmall
                            font.weight: Font.DemiBold
                            text: rowCard.actionLabel !== "" ? rowCard.actionLabel : rowCard.valueText
                        }
                    }

                    // 5) Read-only info / status badge
                    StyledText {
                        visible: rowCard.itemType === "info"
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        horizontalAlignment: Text.AlignRight
                        text: rowCard.valueText
                        font.pixelSize: Theme.fontSizeMedium
                        font.weight: Font.Medium
                        color: rowCard.statusColor !== ""
                            ? rowCard.statusColor
                            : (zone.styleTokens ? zone.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant)
                        elide: Text.ElideMiddle
                    }
                }
            }

            Accessible.role: Accessible.ListItem
            Accessible.name: rowCard.label + (rowCard.valueText !== "" ? " " + rowCard.valueText : "")
            Accessible.focused: rowCard.focused
            Accessible.ignored: zone.inert
        }
    }
}
