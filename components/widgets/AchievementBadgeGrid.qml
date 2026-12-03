pragma ComponentBehavior: Bound
import QtQuick
import qs.Common
import qs.Widgets
import "../../core/interaction"
import "../primitives/surfaces"

// Virtualized scrollable grid of achievement badge icons. Cursor moves freely
// with the D-pad (no LT/RT cycling here); X pins/unpins the selected
// achievement for Home, and Y opens the game picker carousel.
SlantedSurface {
    id: panel

    property var model: []
    property string selectedKey: ""
    property string pinnedKey: ""
    property string zoneId: "achievements-grid"
    property string layerName: "dashboard"
    property bool defaultFocus: true
    property var layerManager: null
    property var navigationManager: null
    property var iconsPadManager: null
    property var i18n: null

    readonly property alias focusZone: zone
    readonly property var selectedTarget: model.find(entry => entry.key === selectedKey) ?? null
    readonly property int selectedIndex: model.findIndex(entry => entry.key === selectedKey)

    property real tileSize: 80
    property real tileSpacing: 12

    signal leftOutRequested()
    signal pinToggleRequested(var entry)
    signal gamePickerRequested()

    function tr(key, fallback) {
        return i18n ? i18n.t(key, fallback) : fallback
    }

    function sync() {
        if (!model.some(entry => entry.key === selectedKey))
            selectedKey = model[0]?.key ?? ""
        const index = model.findIndex(entry => entry.key === selectedKey)
        if (index >= 0) {
            if (zone.currentSubIndex !== index)
                zone.currentSubIndex = index
            grid.positionViewAtIndex(index, GridView.Contain)
        }
    }

    role: "card"
    skewAngle: 0
    radius: 24
    surfaceOpacity: 0.68

    onModelChanged: sync()
    onSelectedKeyChanged: sync()
    Component.onCompleted: sync()

    FocusZone {
        id: zone
        anchors.fill: parent
        anchors.margins: Theme.spacingL
        zoneId: panel.zoneId
        layerName: panel.layerName
        layerManager: panel.layerManager
        navigationManager: panel.navigationManager
        defaultFocus: panel.defaultFocus
        showFocusRing: false
        subItemCount: 0
        actionHints: {
            const hints = []
            if (panel.selectedTarget) {
                hints.push({
                    action: "I.Action",
                    labelKey: panel.pinnedKey === panel.selectedKey ? "achievements.unpin" : "achievements.pin",
                    fallback: panel.pinnedKey === panel.selectedKey ? "Unpin" : "Pin to Home"
                })
            }
            hints.push({ action: "I.Options", labelKey: "achievements.choose_game", fallback: "Select game" })
            return hints
        }
        onSecondaryTriggered: {
            if (panel.selectedTarget)
                panel.pinToggleRequested(panel.selectedTarget)
        }
        onOptionsTriggered: panel.gamePickerRequested()
        onDpadUnhandled: direction => {
            const count = panel.model.length
            if (count <= 0)
                return
            const idx = Math.max(0, panel.selectedIndex)
            const cols = Math.max(1, grid.columns)
            let next = idx
            if (direction === "right") {
                next = Math.min(count - 1, idx + 1)
            } else if (direction === "left") {
                next = Math.max(0, idx - 1)
            } else if (direction === "down") {
                if (idx + cols < count)
                    next = idx + cols
            } else if (direction === "up") {
                if (idx >= cols)
                    next = idx - cols
            }
            if (next !== idx)
                panel.selectedKey = panel.model[next]?.key ?? ""
        }

        GridView {
            id: grid
            anchors.fill: parent
            clip: true
            model: panel.model
            readonly property int columns: Math.max(1, Math.floor((width + panel.tileSpacing) / (panel.tileSize + panel.tileSpacing)))
            cellWidth: Math.floor(width / columns)
            cellHeight: panel.tileSize + panel.tileSpacing
            currentIndex: panel.selectedIndex

            delegate: Item {
                id: cell
                required property var modelData
                required property int index

                width: grid.cellWidth
                height: grid.cellHeight

                AchievementBadgeTile {
                    anchors.centerIn: parent
                    width: Math.min(panel.tileSize, parent.width - panel.tileSpacing)
                    height: Math.min(panel.tileSize, parent.height - panel.tileSpacing)
                    entry: cell.modelData
                    itemIndex: cell.index
                    selected: cell.index === panel.selectedIndex
                    focused: zone.active && selected
                    pinned: panel.pinnedKey !== "" && panel.pinnedKey === (cell.modelData?.key ?? "")
                    styleTokens: panel.styleTokens
                    motionTokens: panel.motionTokens
                    iconsPadManager: panel.iconsPadManager
                    onPicked: entry => {
                        if (!zone.requestZoneFocus())
                            return
                        panel.selectedKey = entry?.key ?? ""
                    }
                }
            }
        }
    }
}
