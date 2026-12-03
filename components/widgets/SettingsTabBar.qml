pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Widgets
import "../primitives/glyphs"

// Horizontal category tab bar for Settings, driven by LT/RT triggers and
// direct pointer clicks without stealing D-pad focus from the form list.
Item {
    id: bar

    property var categories: []
    property int currentIndex: 0
    property var styleTokens: null
    property var motionTokens: null
    property var iconsPadManager: null
    property bool inert: false

    signal tabSelected(int tabIndex)

    implicitHeight: 52
    implicitWidth: row.implicitWidth

    readonly property int animMs: motionTokens ? motionTokens.duration(160) : 160
    readonly property int animCurve: motionTokens ? motionTokens.curveType("OutCubic") : Easing.OutCubic

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.spacingS

        InputGlyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: bar.iconsPadManager !== null
            iconsPadManager: bar.iconsPadManager
            styleTokens: bar.styleTokens
            action: "I.ActionOption.L"
            iconSize: 22
            badgeSize: 30
            keyHeight: 26
        }

        Repeater {
            model: bar.categories

            StyledRect {
                id: tabPill

                required property int index
                required property var modelData

                readonly property bool selected: index === bar.currentIndex
                readonly property string uiIcon: bar.iconsPadManager && modelData.icon
                    ? bar.iconsPadManager.resolveUiIcon(modelData.icon)
                    : ""
                readonly property color fillColor: selected
                    ? (bar.styleTokens ? bar.styleTokens.m3Primary : Theme.primary)
                    : (tabHover.hovered
                        ? (bar.styleTokens ? bar.styleTokens.m3SurfaceHighest : Theme.surfaceContainerHighest)
                        : (bar.styleTokens ? bar.styleTokens.m3SurfaceContainer : Theme.surfaceContainerHigh))
                readonly property color labelColor: selected
                    ? (bar.styleTokens ? bar.styleTokens.m3OnPrimary : Theme.onPrimary)
                    : (bar.styleTokens ? bar.styleTokens.m3OnSurface : Theme.onSurface)

                width: tabContent.implicitWidth + Theme.spacingL * 2
                height: 44
                radius: height / 2
                color: fillColor
                border.color: selected
                    ? "transparent"
                    : (bar.styleTokens ? bar.styleTokens.m3OutlineVariant : Theme.outlineVariant)
                border.width: selected ? 0 : 1

                Behavior on color {
                    enabled: bar.animMs > 0
                    ColorAnimation { duration: bar.animMs; easing.type: bar.animCurve }
                }

                Row {
                    id: tabContent
                    anchors.centerIn: parent
                    spacing: Theme.spacingS

                    DankIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: tabPill.uiIcon !== ""
                        name: tabPill.uiIcon
                        size: 18
                        color: tabPill.labelColor
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: tabPill.modelData.label || ""
                        font.pixelSize: Theme.fontSizeMedium
                        font.weight: tabPill.selected ? Font.DemiBold : Font.Medium
                        color: tabPill.labelColor
                    }
                }

                HoverHandler {
                    id: tabHover
                    enabled: !bar.inert
                }

                TapHandler {
                    enabled: !bar.inert
                    onTapped: bar.tabSelected(tabPill.index)
                }

                Accessible.role: Accessible.PageTab
                Accessible.name: tabPill.modelData.label || ""
                Accessible.selected: tabPill.selected
                Accessible.ignored: bar.inert
            }
        }

        InputGlyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: bar.iconsPadManager !== null
            iconsPadManager: bar.iconsPadManager
            styleTokens: bar.styleTokens
            action: "I.ActionOption.R"
            iconSize: 22
            badgeSize: 30
            keyHeight: 26
        }
    }
}
