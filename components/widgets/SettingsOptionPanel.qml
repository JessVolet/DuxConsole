pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.Common
import qs.Widgets
import "../../core/interaction"
import "../primitives/surfaces"
import "../primitives/text"

// Right-hand scrollable settings list for the active category. Supports D-pad
// Up/Down, A / RT / LT to cycle or run actions, and Left to return to the rail.
SlantedSurface {
    id: panel

    property string categoryTitle: ""
    property string categorySubtitle: ""
    property var items: []
    property string zoneId: "settings-options"
    property string layerName: "dashboard"
    property var layerManager: null
    property var navigationManager: null
    property var i18n: null

    readonly property alias focusZone: zone
    readonly property int currentIndex: Math.max(0, Math.min(items.length - 1, zone.currentSubIndex))
    readonly property var currentItem: items[currentIndex] ?? null

    signal backToCategoriesRequested()
    signal itemTriggered(var item, int delta)

    function _syncSelection() {
        if (items.length <= 0) {
            zone.currentSubIndex = 0
            return
        }
        if (zone.currentSubIndex >= items.length)
            zone.currentSubIndex = items.length - 1
        list.positionViewAtIndex(currentIndex, ListView.Contain)
    }

    role: "card"
    skewAngle: 0
    radius: 24
    surfaceOpacity: 0.72

    onItemsChanged: _syncSelection()

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.spacingXL
        spacing: Theme.spacingL

        SectionTitle {
            Layout.fillWidth: true
            title: panel.categoryTitle
            subtitle: panel.categorySubtitle
            titleSize: Theme.fontSizeXLarge
            styleTokens: panel.styleTokens
        }

        FocusZone {
            id: zone
            Layout.fillWidth: true
            Layout.fillHeight: true
            zoneId: panel.zoneId
            layerName: panel.layerName
            layerManager: panel.layerManager
            navigationManager: panel.navigationManager
            showFocusRing: false
            subItemCount: panel.items.length
            actionHints: {
                const item = panel.currentItem
                if (!item || item.readOnly || item.disabled)
                    return []
                const hints = [{ action: "I.Accept", labelKey: "hints.accept", fallback: "Accept" }]
                if (item.cyclable) {
                    hints.push({ action: "I.ActionOption.L", labelKey: "hints.cycle", fallback: "Cycle" })
                    hints.push({ action: "I.ActionOption.R", labelKey: "hints.cycle", fallback: "Cycle" })
                }
                return hints
            }
            onActivated: index => {
                const item = panel.items[index]
                if (item && !item.disabled && !item.readOnly)
                    panel.itemTriggered(item, 1)
            }
            onDpadUnhandled: direction => {
                const count = panel.items.length
                if (direction === "left") {
                    panel.backToCategoriesRequested()
                    return
                }
                if (count <= 0)
                    return
                if (direction === "up")
                    zone.currentSubIndex = (zone.currentSubIndex - 1 + count) % count
                else if (direction === "down")
                    zone.currentSubIndex = (zone.currentSubIndex + 1) % count
                list.positionViewAtIndex(zone.currentSubIndex, ListView.Contain)
            }
            onSubItemCycled: (index, delta) => {
                // Only cycle values when user explicitly presses LT/RT while on a cyclable item;
                // revert subItem index if current item is cyclable so LT/RT edits its value instead of moving rows.
                const prevIdx = (index - delta + panel.items.length) % Math.max(1, panel.items.length)
                const prevItem = panel.items[prevIdx]
                if (prevItem && prevItem.cyclable && !prevItem.disabled) {
                    zone.currentSubIndex = prevIdx
                    panel.itemTriggered(prevItem, delta)
                } else {
                    list.positionViewAtIndex(index, ListView.Contain)
                }
            }

            ListView {
                id: list
                anchors.fill: parent
                clip: true
                spacing: Theme.spacingM
                model: panel.items
                currentIndex: panel.currentIndex

                delegate: SlantedSurface {
                    id: rowCard
                    required property var modelData
                    required property int index

                    width: list.width
                    height: modelData.subtitle ? 72 : 56
                    role: "card"
                    contained: true
                    skewAngle: 0
                    radius: 16
                    surfaceOpacity: focused ? 0.94 : 0.76
                    disabled: modelData.disabled === true
                    selected: index === panel.currentIndex
                    focused: zone.active && selected
                    styleTokens: panel.styleTokens
                    motionTokens: panel.motionTokens

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spacingL
                        anchors.rightMargin: Theme.spacingL
                        spacing: Theme.spacingM

                        Column {
                            Layout.fillWidth: true
                            spacing: 2

                            StyledText {
                                width: parent.width
                                text: rowCard.modelData.label ?? ""
                                elide: Text.ElideRight
                                font.pixelSize: Theme.fontSizeMedium
                                font.weight: Font.DemiBold
                                color: panel.styleTokens ? panel.styleTokens.onSurfaceColor("card") : Theme.onSurface
                            }

                            StyledText {
                                width: parent.width
                                visible: Boolean(rowCard.modelData.subtitle)
                                text: rowCard.modelData.subtitle ?? ""
                                elide: Text.ElideRight
                                font.pixelSize: Theme.fontSizeSmall
                                color: panel.styleTokens ? panel.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
                            }
                        }

                        Rectangle {
                            visible: (rowCard.modelData.value ?? "") !== ""
                            radius: 12
                            color: {
                                if (rowCard.modelData.status === "ok")
                                    return panel.styleTokens ? panel.styleTokens.accentColor : Theme.primary
                                if (rowCard.modelData.status === "error")
                                    return panel.styleTokens ? panel.styleTokens.errorColor : Theme.error
                                return panel.styleTokens ? panel.styleTokens.m3SurfaceHigh : Theme.surfaceContainerHigh
                            }
                            implicitWidth: valLabel.implicitWidth + Theme.spacingM * 2
                            implicitHeight: valLabel.implicitHeight + 8

                            StyledText {
                                id: valLabel
                                anchors.centerIn: parent
                                text: rowCard.modelData.value ?? ""
                                font.pixelSize: Theme.fontSizeSmall
                                font.weight: Font.DemiBold
                                color: {
                                    if (rowCard.modelData.status === "ok" || rowCard.modelData.status === "error")
                                        return panel.styleTokens ? panel.styleTokens.m3OnPrimary : Theme.onPrimary
                                    return panel.styleTokens ? panel.styleTokens.onSurfaceColor("card") : Theme.onSurface
                                }
                            }
                        }
                    }

                    TapHandler {
                        enabled: rowCard.modelData.disabled !== true
                        onTapped: {
                            zone.requestZoneFocus()
                            zone.currentSubIndex = rowCard.index
                            if (!rowCard.modelData.readOnly)
                                panel.itemTriggered(rowCard.modelData, 1)
                        }
                    }
                }
            }
        }
    }
}
