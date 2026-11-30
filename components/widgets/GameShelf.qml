pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import "../../core/interaction"
import "../primitives/text"

// Horizontal game shelf with its own focus zone. One selection authority:
// selectedIndex is mirrored to currentSubIndex with guarded writes.
FocusZone {
    id: shelf

    property string title: ""
    property string badgeText: ""
    property var items: []
    property int selectedIndex: 0
    property int visibleItems: 5
    property var styleTokens: null
    property var motionTokens: null

    signal launchRequested(var item)

    readonly property var selectedItem: itemAt(selectedIndex)

    showFocusRing: false
    visible: items.length > 0
    enabled: items.length > 0
    subItemCount: items.length
    actionHints: items.length > 0 ? [
        { action: "I.Accept", labelKey: "launcher.hint_play", fallback: "Play" },
        { action: "I.ActionOption.L", labelKey: "hints.cycle", fallback: "Cycle" },
        { action: "I.ActionOption.R", labelKey: "hints.cycle", fallback: "Cycle" }
    ] : []

    implicitHeight: visible ? header.implicitHeight + Theme.spacingS + carousel.implicitHeight : 0

    readonly property real _cardWidth: Math.max(96, Math.min(150, width / 7.4))
    readonly property real _cardHeight: _cardWidth * 1.28
    readonly property real _selectedWidth: _cardWidth * 1.24
    readonly property real _selectedHeight: _cardHeight * 1.16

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
        if (selectedIndex !== currentSubIndex)
            selectedIndex = currentSubIndex
    }
    onSelectedIndexChanged: {
        _clampSelection()
        if (currentSubIndex !== selectedIndex)
            currentSubIndex = selectedIndex
    }
    onActivated: index => {
        const item = itemAt(index)
        if (item)
            shelf.launchRequested(item)
    }
    onVisibleChanged: {
        if (visible)
            _clampSelection()
    }

    SectionTitle {
        id: header
        width: shelf.width
        title: shelf.title
        badgeText: shelf.badgeText
        role: "card"
        titleSize: Theme.fontSizeLarge
        styleTokens: shelf.styleTokens
    }

    CarouselView {
        id: carousel
        anchors.top: header.bottom
        anchors.topMargin: Theme.spacingS
        width: shelf.width
        height: implicitHeight
        model: shelf.items
        currentIndex: shelf.selectedIndex
        focused: shelf.active
        motionTokens: shelf.motionTokens
        maxVisibleItems: shelf.visibleItems
        cardWidth: shelf._cardWidth
        cardHeight: shelf._cardHeight
        selectedWidth: shelf._selectedWidth
        selectedHeight: shelf._selectedHeight
        spacing: Theme.spacingM

        delegate: GameCard {
            styleTokens: shelf.styleTokens
        }
    }
}
