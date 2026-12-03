pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Common
import qs.Widgets
import "../../core/interaction"

// 2x2 grid card for SettingsScreen. Holds a single FocusZone so NavigationManager
// moves cleanly between the 4 category cards; A / click opens the category modal,
// and LT / RT triggers an optional safe quick action.
FocusZone {
    id: card

    property string title: ""
    property string subtitle: ""
    property url iconSource: ""
    property var summaryItems: []   // Array of { label: string, value: string }
    property var styleTokens: null
    property var motionTokens: null

    signal openRequested()
    signal quickActionRequested(int delta)

    readonly property int animMs: motionTokens ? motionTokens.duration(150) : 150
    readonly property int animCurve: motionTokens ? motionTokens.curveType("OutCubic") : Easing.OutCubic

    showFocusRing: true
    ringRadius: Theme.cornerRadius
    subItemCount: 3
    currentSubIndex: 1
    wrapSubItems: true

    onActivated: openRequested()
    onSubItemCycled: (_, delta) => {
        currentSubIndex = 1
        quickActionRequested(delta)
    }

    StyledRect {
        anchors.fill: parent
        radius: Theme.cornerRadius
        color: card.active
            ? (card.styleTokens ? card.styleTokens.m3SurfaceHighest : Theme.surfaceContainerHighest)
            : (cardHover.hovered
                ? (card.styleTokens ? card.styleTokens.m3SurfaceHigh : Theme.surfaceContainerHigh)
                : (card.styleTokens ? card.styleTokens.cardColor(card.styleTokens.cardOpacity) : Theme.surfaceContainer))
        border.color: card.active
            ? (card.styleTokens ? card.styleTokens.m3Primary : Theme.primary)
            : (card.styleTokens ? card.styleTokens.m3OutlineVariant : Theme.outlineVariant)
        border.width: card.active ? 2 : 1

        Behavior on color {
            enabled: card.animMs > 0
            ColorAnimation { duration: card.animMs; easing.type: card.animCurve }
        }

        Column {
            anchors.fill: parent
            anchors.margins: Theme.spacingXL
            spacing: Theme.spacingM

            Row {
                width: parent.width
                spacing: Theme.spacingM

                StyledRect {
                    width: 48
                    height: 48
                    radius: 14
                    anchors.verticalCenter: parent.verticalCenter
                    color: card.active
                        ? (card.styleTokens ? card.styleTokens.m3Primary : Theme.primary)
                        : (card.styleTokens ? card.styleTokens.m3SurfaceHighest : Theme.surfaceContainerHighest)

                    Image {
                        anchors.centerIn: parent
                        width: 26
                        height: 26
                        source: card.iconSource
                        sourceSize: Qt.size(52, 52)
                        fillMode: Image.PreserveAspectFit
                        visible: card.iconSource.toString() !== ""
                        layer.enabled: true
                        layer.effect: MultiEffect {
                            colorization: 1.0
                            colorizationColor: card.active
                                ? (card.styleTokens ? card.styleTokens.m3OnPrimary : Theme.onPrimary)
                                : (card.styleTokens ? card.styleTokens.m3Primary : Theme.primary)
                        }
                    }
                }

                Column {
                    width: Math.max(120, parent.width - 48 - Theme.spacingM)
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    StyledText {
                        width: parent.width
                        text: card.title
                        font.pixelSize: Theme.fontSizeLarge
                        font.weight: Font.Bold
                        color: card.styleTokens ? card.styleTokens.m3OnSurface : Theme.onSurface
                        elide: Text.ElideRight
                    }

                    StyledText {
                        visible: card.subtitle !== ""
                        width: parent.width
                        text: card.subtitle
                        font.pixelSize: Theme.fontSizeSmall
                        color: card.styleTokens ? card.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
                        elide: Text.ElideRight
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: card.styleTokens ? card.styleTokens.m3OutlineVariant : Theme.outlineVariant
                opacity: 0.6
            }

            Column {
                width: parent.width
                spacing: Theme.spacingS

                Repeater {
                    model: card.summaryItems

                    Row {
                        required property var modelData
                        width: parent.width
                        spacing: Theme.spacingM

                        StyledText {
                            width: parent.width * 0.48
                            text: String(modelData.label || "")
                            font.pixelSize: Theme.fontSizeMedium
                            color: card.styleTokens ? card.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
                            elide: Text.ElideRight
                        }

                        StyledText {
                            width: parent.width * 0.52 - Theme.spacingM
                            horizontalAlignment: Text.AlignRight
                            text: String(modelData.value || "")
                            font.pixelSize: Theme.fontSizeMedium
                            font.weight: Font.DemiBold
                            color: card.styleTokens ? card.styleTokens.m3OnSurface : Theme.onSurface
                            elide: Text.ElideMiddle
                        }
                    }
                }
            }
        }

        HoverHandler {
            id: cardHover
            enabled: !card.inert
        }

        TapHandler {
            enabled: !card.inert
            onTapped: {
                card.requestZoneFocus()
                card.openRequested()
            }
        }
    }

    Accessible.role: Accessible.Button
    Accessible.name: card.title
    Accessible.focused: card.active
    Accessible.ignored: card.inert
}
