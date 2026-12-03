pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets as DCommon
import "../../core/interaction"
import "../primitives/surfaces"

// Left category rail for Settings: 5 sections (Gamepad, Captures, DuxConsole,
// dconsole, Info). D-pad Up/Down switches categories; Right or A enters options.
SlantedSurface {
    id: panel

    property var categories: []
    property string selectedId: "gamepad"
    property string zoneId: "settings-categories"
    property string layerName: "dashboard"
    property bool defaultFocus: true
    property var layerManager: null
    property var navigationManager: null
    property var iconsPadManager: null
    property var i18n: null

    readonly property alias focusZone: zone
    readonly property int selectedIndex: Math.max(0, categories.findIndex(c => c.id === selectedId))

    signal enterOptionsRequested()

    function syncIndex() {
        if (zone.currentSubIndex !== selectedIndex)
            zone.currentSubIndex = selectedIndex
    }

    role: "card"
    skewAngle: 0
    radius: 24
    surfaceOpacity: 0.72

    onSelectedIdChanged: syncIndex()
    onCategoriesChanged: syncIndex()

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
        subItemCount: panel.categories.length
        actionHints: [
            { action: "I.Accept", labelKey: "hints.accept", fallback: "Accept" },
            { action: "I.ActionOption.L", labelKey: "hints.cycle", fallback: "Cycle" },
            { action: "I.ActionOption.R", labelKey: "hints.cycle", fallback: "Cycle" }
        ]
        onSubItemCycled: index => {
            const cat = panel.categories[index]
            if (cat)
                panel.selectedId = cat.id
        }
        onActivated: panel.enterOptionsRequested()
        onDpadUnhandled: direction => {
            if (direction === "up")
                zone.cycleSubItem(-1)
            else if (direction === "down")
                zone.cycleSubItem(1)
            else if (direction === "right")
                panel.enterOptionsRequested()
        }

        Column {
            anchors.fill: parent
            spacing: Theme.spacingM

            Repeater {
                model: panel.categories

                delegate: SlantedSurface {
                    id: catTile
                    required property var modelData
                    required property int index

                    width: parent.width
                    height: Math.max(64, Math.floor((zone.height - Theme.spacingM * Math.max(0, panel.categories.length - 1)) / Math.max(1, panel.categories.length)))
                    role: "card"
                    contained: true
                    skewAngle: 0
                    radius: 18
                    surfaceOpacity: selected ? 0.92 : 0.70
                    selected: modelData.id === panel.selectedId
                    focused: zone.active && selected
                    styleTokens: panel.styleTokens
                    motionTokens: panel.motionTokens

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spacingL
                        anchors.rightMargin: Theme.spacingL
                        spacing: Theme.spacingM

                        DCommon.DIcon {
                            visible: name !== ""
                            name: panel.iconsPadManager && typeof panel.iconsPadManager.resolveUiName === "function"
                                ? panel.iconsPadManager.resolveUiName(catTile.modelData.icon ?? "")
                                : ""
                            size: 22
                            color: catTile.selected
                                ? (panel.styleTokens ? panel.styleTokens.accentColor : Theme.primary)
                                : (panel.styleTokens ? panel.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant)
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: catTile.modelData.label ?? ""
                            elide: Text.ElideRight
                            font.pixelSize: Theme.fontSizeLarge
                            font.weight: catTile.selected ? Font.Bold : Font.Medium
                            color: panel.styleTokens ? panel.styleTokens.onSurfaceColor("card") : Theme.onSurface
                        }
                    }

                    TapHandler {
                        onTapped: {
                            zone.requestZoneFocus()
                            panel.selectedId = catTile.modelData.id
                        }
                    }
                }
            }
        }
    }
}
