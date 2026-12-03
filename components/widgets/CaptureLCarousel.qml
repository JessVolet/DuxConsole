pragma ComponentBehavior: Bound
import QtQuick
import qs.Common

// L-shaped capture gallery: slots run along the bottom row and then up the
// right column. Not reachable by D-pad cursor; driven by LT/RT via step()
// while keeping the cursor slot fixed and items shifting circularly around it.
Item {
    id: widget

    property var model: []
    property string selectedKey: ""
    property var styleTokens: null
    property var motionTokens: null
    property var i18n: null
    property var iconsPadManager: null

    property int bottomSlots: 7
    property int sideSlots: 4
    property real tileWidth: 190
    property real tileHeight: 168
    property real selectedWidthRatio: 1.4
    property real sideTileWidth: 140
    property real sideTileHeight: 140
    property real spacing: 14
    property real backdropPad: 10

    readonly property int totalSlots: bottomSlots + sideSlots
    readonly property int cursorSlot: model.length > 1 ? 1 : 0
    readonly property var selectedTarget: model.find(entry => entry.key === selectedKey) ?? null
    readonly property int selectedIndex: model.findIndex(entry => entry.key === selectedKey)
    readonly property Item selectedTileItem: selectedIndex >= 0 ? cards.itemAt(selectedIndex) : null

    readonly property real effectiveTileWidth: width > 0
        ? Math.max(96, (width - (bottomSlots - 1) * spacing) / (bottomSlots - 1 + selectedWidthRatio))
        : tileWidth
    readonly property real effectiveSelectedWidth: effectiveTileWidth * selectedWidthRatio

    // Side tiles are square (1:1) and shrink to the height left above the
    // bottom row so the L never runs past the viewport on short outputs.
    readonly property real sideColumnSpace: Math.max(0, height - tileHeight - spacing * (sideSlots + 1))
    readonly property real effectiveSideTileSize: Math.max(64, Math.min(effectiveTileWidth, sideTileHeight, sideColumnSpace / Math.max(1, sideSlots)))
    readonly property real effectiveSideTileWidth: effectiveSideTileSize
    readonly property real effectiveSideTileHeight: effectiveSideTileSize
    readonly property real sideTopY: height - tileHeight - spacing - sideSlots * effectiveSideTileSize - Math.max(0, sideSlots - 1) * spacing

    signal optionsRequested(string key)
    signal expandRequested(string key)

    function tr(key, fallback) {
        return i18n ? i18n.t(key, fallback) : fallback
    }

    function sync() {
        if (!model.some(entry => entry.key === selectedKey))
            selectedKey = model[0]?.key ?? ""
    }

    function step(delta) {
        const count = model.length
        if (count <= 0)
            return
        const base = selectedIndex >= 0 ? selectedIndex : 0
        const next = (base + delta + count) % count
        selectedKey = model[next]?.key ?? ""
    }

    function slotFor(index) {
        const count = model.length
        if (count <= 0 || selectedIndex < 0)
            return -1
        if (count === 1)
            return index === 0 ? 0 : -1
        const offset = (index - selectedIndex + count) % count
        if (offset === count - 1)
            return 0
        if (offset < totalSlots - 1)
            return 1 + offset
        return -1
    }

    function slotGeometry(slot) {
        const w = effectiveTileWidth
        const sw = effectiveSelectedWidth
        if (slot < 0)
            return { x: width, y: height - tileHeight, w: w, h: tileHeight }
        if (slot < bottomSlots) {
            const extra = slot > cursorSlot ? (sw - w) : 0
            return {
                x: slot * (w + spacing) + extra,
                y: height - tileHeight,
                w: slot === cursorSlot ? sw : w,
                h: tileHeight
            }
        }
        const side = slot - bottomSlots
        const sideHeight = effectiveSideTileHeight
        return {
            x: width - effectiveSideTileWidth,
            y: height - tileHeight - spacing - (side + 1) * sideHeight - side * spacing,
            w: effectiveSideTileWidth,
            h: sideHeight
        }
    }

    onModelChanged: sync()
    onSelectedKeyChanged: sync()
    Component.onCompleted: sync()

    Item {
        id: lBackdrop
        anchors.fill: parent
        visible: widget.model.length > 0
        opacity: 0.65

        Rectangle {
            x: -widget.backdropPad
            y: widget.height - widget.tileHeight - widget.backdropPad
            width: widget.width + widget.backdropPad * 2
            height: widget.tileHeight + widget.backdropPad * 2
            radius: 22
            color: widget.styleTokens ? widget.styleTokens.surfaceColor("card", 1.0) : Theme.surfaceContainerHigh
        }

        Rectangle {
            x: widget.width - widget.effectiveSideTileSize - widget.backdropPad
            y: widget.sideTopY - widget.backdropPad
            width: widget.effectiveSideTileSize + widget.backdropPad * 2
            height: widget.height - widget.sideTopY + widget.backdropPad * 2
            radius: 22
            color: widget.styleTokens ? widget.styleTokens.surfaceColor("card", 1.0) : Theme.surfaceContainerHigh
        }
    }

    Repeater {
        id: cards
        model: widget.model

        delegate: CaptureTile {
            id: tileDelegate
            required property var modelData
            required property int index

            readonly property int slot: widget.slotFor(index)
            readonly property bool inWindow: slot >= 0 && slot < widget.totalSlots
            readonly property var geo: widget.slotGeometry(slot)
            property bool _wasInWindow: false

            onInWindowChanged: Qt.callLater(() => {
                if (tileDelegate)
                    tileDelegate._wasInWindow = tileDelegate.inWindow
            })
            Component.onCompleted: _wasInWindow = inWindow

            visible: inWindow
            x: geo.x
            y: geo.y
            width: geo.w
            height: geo.h
            entry: modelData
            selected: index === widget.selectedIndex
            focused: selected
            styleTokens: widget.styleTokens
            motionTokens: widget.motionTokens
            i18n: widget.i18n
            iconsPadManager: widget.iconsPadManager
            onPicked: entry => {
                widget.selectedKey = entry?.key ?? ""
            }

            Behavior on x {
                enabled: tileDelegate._wasInWindow && tileDelegate.inWindow && widget.visible
                NumberAnimation {
                    duration: widget.motionTokens?.durationNormal ?? 0
                    easing.type: widget.motionTokens?.easingSnappy ?? Easing.Linear
                }
            }
            Behavior on y {
                enabled: tileDelegate._wasInWindow && tileDelegate.inWindow && widget.visible
                NumberAnimation {
                    duration: widget.motionTokens?.durationNormal ?? 0
                    easing.type: widget.motionTokens?.easingSnappy ?? Easing.Linear
                }
            }
            Behavior on width {
                enabled: tileDelegate._wasInWindow && tileDelegate.inWindow && widget.visible
                NumberAnimation {
                    duration: widget.motionTokens?.durationNormal ?? 0
                    easing.type: widget.motionTokens?.easingSnappy ?? Easing.Linear
                }
            }
        }
    }
}
