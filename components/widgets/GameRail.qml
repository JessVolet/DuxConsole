pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import "../../core/interaction"
import "../primitives/buttons"
import "../primitives/feedback"
import "../primitives/text"

// Horizontal game rail for the overlay Home. One selection authority:
// selectedIndex is mirrored to currentSubIndex with guarded writes.
FocusZone {
    id: rail

    property string title: ""
    property string badgeText: ""
    property string seeAllLabel: ""
    property var items: []
    property bool loading: false
    property string emptyText: ""
    property int selectedIndex: 0
    property int maxVisibleItems: 6
    property real coverRatio: 2 / 3
    property real footerHeight: 52
    property int titleLines: 1
    property var styleTokens: null
    property var motionTokens: null
    property var iconsPadManager: null
    property bool screenActive: true

    signal itemActivated(var item)
    signal itemSelected(var item)
    signal optionsRequested(var item)
    signal quickActionRequested(var item)
    signal detailsRequested(var item)
    signal seeAllRequested()

    readonly property var selectedItem: itemAt(selectedIndex)
    readonly property real cardWidth: Math.max(120, Math.min(196, width / 7))
    readonly property real selectedWidth: cardWidth * 1.12

    showFocusRing: false
    enabled: items.length > 0
    subItemCount: items.length
    expandable: items.length > 0
    actionHints: items.length > 0 ? [
        { action: "I.Accept", labelKey: "hints.accept", fallback: "Accept" },
        { action: "I.Action", labelKey: "hints.quick_action", fallback: "Quick action" },
        { action: "I.Options", labelKey: "hints.options", fallback: "Options" },
        { action: "I.ActionOption.L", labelKey: "hints.cycle", fallback: "Cycle" },
        { action: "I.ActionOption.R", labelKey: "hints.cycle", fallback: "Cycle" }
    ] : []

    implicitHeight: header.implicitHeight + Theme.spacingS
        + (loading && items.length === 0 ? cardWidth / coverRatio + footerHeight + Theme.spacingM
            : carousel.implicitHeight)

    function itemAt(index) {
        if (index < 0 || index >= items.length)
            return null
        return items[index]
    }

    function _clampSelection() {
        if (items.length === 0) {
            selectedIndex = 0
            currentSubIndex = 0
            return
        }
        if (selectedIndex < 0 || selectedIndex >= items.length) {
            selectedIndex = 0
            currentSubIndex = 0
        }
    }

    onItemsChanged: _clampSelection()
    onCurrentSubIndexChanged: {
        if (selectedIndex !== currentSubIndex) {
            selectedIndex = currentSubIndex
            rail.itemSelected(itemAt(selectedIndex))
        }
    }
    onSelectedIndexChanged: {
        _clampSelection()
        if (currentSubIndex !== selectedIndex)
            currentSubIndex = selectedIndex
    }
    onActivated: {
        const item = itemAt(currentSubIndex)
        if (item)
            rail.itemActivated(item)
    }
    onOptionsTriggered: {
        const item = itemAt(currentSubIndex)
        if (item)
            rail.optionsRequested(item)
    }
    onExpandRequested: {
        const item = itemAt(currentSubIndex)
        if (item)
            rail.detailsRequested(item)
    }
    SectionTitle {
        id: header
        width: rail.width - (rail.seeAllLabel !== "" ? 140 : 0)
        title: rail.title
        badgeText: rail.badgeText
        role: "card"
        titleSize: Theme.fontSizeLarge
        styleTokens: rail.styleTokens
    }

    ActionPill {
        anchors.right: parent.right
        anchors.top: parent.top
        visible: rail.seeAllLabel !== "" && rail.items.length > 0
        text: rail.seeAllLabel
        glyphAction: ""
        iconsPadManager: rail.iconsPadManager
        styleTokens: rail.styleTokens
        onClicked: rail.seeAllRequested()
    }

    CarouselView {
        id: carousel
        anchors.top: header.bottom
        anchors.topMargin: Theme.spacingS
        width: rail.width
        height: implicitHeight
        visible: rail.items.length > 0
        model: rail.items
        currentIndex: rail.selectedIndex
        focused: rail.active
        motionTokens: rail.motionTokens
        maxVisibleItems: rail.maxVisibleItems
        alignLeft: true
        cardWidth: rail.cardWidth
        cardHeight: rail.cardWidth / rail.coverRatio + rail.footerHeight
        selectedWidth: rail.selectedWidth
        selectedHeight: rail.selectedWidth / rail.coverRatio + rail.footerHeight
        spacing: Theme.spacingL

        delegate: GameCard {
            styleTokens: rail.styleTokens
            motionTokens: rail.motionTokens
            screenActive: rail.screenActive
            coverRatio: rail.coverRatio
            footerHeight: rail.footerHeight
            titleLines: rail.titleLines
            onClicked: itemData => rail.itemActivated(itemData)
        }
    }

    Row {
        anchors.top: header.bottom
        anchors.topMargin: Theme.spacingS
        spacing: Theme.spacingL
        clip: true
        visible: rail.loading && rail.items.length === 0

        Repeater {
            model: 6
            delegate: SkeletonBlock {
                width: rail.cardWidth
                height: rail.cardWidth / rail.coverRatio + rail.footerHeight
                styleTokens: rail.styleTokens
                motionTokens: rail.motionTokens
                active: rail.screenActive
            }
        }
    }

    StatePanel {
        anchors.top: header.bottom
        anchors.topMargin: Theme.spacingS
        width: rail.width
        visible: !rail.loading && rail.items.length === 0 && rail.emptyText !== ""
        compact: true
        status: "empty"
        message: rail.emptyText
        styleTokens: rail.styleTokens
        motionTokens: rail.motionTokens
        iconsPadManager: rail.iconsPadManager
    }
}
