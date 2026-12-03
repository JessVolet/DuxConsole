pragma ComponentBehavior: Bound
import QtQuick
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets as DCommon
import "../../components/widgets"
import "../../components/primitives/surfaces"
import "../../components/primitives/text"
import "../../core/interaction"

// Game selector modal using TransformSurface + CarouselView. Browsing games in
// the carousel is purely local; ra.game_achievements is only fetched when the
// user confirms a selection with A or click.
Item {
    id: modal

    property Item sourceItem: null
    property var games: []
    property int selectedGameId: 0
    property var layerManager: null
    property var navigationManager: null
    property var iconsPadManager: null
    property var styleTokens: null
    property var motionTokens: null
    property var i18n: null
    property string layerName: "achievement-game-picker"

    readonly property bool isOpen: layerManager ? layerManager.isLayerActive(layerName) : false
    readonly property bool transformActive: isOpen || transition.progress > 0
    readonly property real targetWidth: Math.min(Math.max(420, modal.width - 64), 880)
    readonly property real targetHeight: Math.min(Math.max(300, modal.height - 64), 400)

    signal gameSelected(int gameId)

    function tr(key, fallback) {
        return i18n ? i18n.t(key, fallback) : fallback
    }

    function confirm(index) {
        const target = games[index]
        if (target)
            modal.gameSelected(target.gameId)
        if (isOpen)
            layerManager?.pop()
    }

    function ensurePickerFocus() {
        if (isOpen && transition.contentReady)
            navigationManager?.ensureFocus(layerName)
    }

    anchors.fill: parent
    visible: transformActive
    z: 160

    onIsOpenChanged: {
        if (isOpen) {
            const idx = games.findIndex(g => g.gameId === selectedGameId)
            zone.currentSubIndex = idx >= 0 ? idx : 0
        }
    }

    onVisibleChanged: {
        if (visible)
            Qt.callLater(modal.ensurePickerFocus)
    }

    Connections {
        target: transition
        function onContentReadyChanged() {
            if (transition.contentReady)
                Qt.callLater(modal.ensurePickerFocus)
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: modal.isOpen
        onClicked: modal.layerManager?.pop()
    }

    TransformSurface {
        id: transition
        sourceItem: modal.sourceItem
        expanded: modal.isOpen
        motionTokens: modal.motionTokens
        styleTokens: modal.styleTokens
        shape: "rounded"
        expandedSize: Qt.size(modal.targetWidth, modal.targetHeight)

        Column {
            id: content
            width: parent ? parent.width : (modal.targetWidth - transition.contentPadding * 2)
            spacing: Theme.spacingM
            opacity: transition.contentOpacity

            SectionTitle {
                width: parent.width
                title: modal.tr("achievements.choose_game", "Select game")
                badgeText: String(modal.games.length)
                titleSize: Theme.fontSizeXLarge
                styleTokens: modal.styleTokens
            }

            FocusZone {
                id: zone
                width: parent.width
                height: carousel.height
                zoneId: "achievement-game-picker-carousel"
                layerName: modal.layerName
                layerManager: modal.layerManager
                navigationManager: modal.navigationManager
                defaultFocus: true
                showFocusRing: false
                enabled: transition.contentReady
                subItemCount: modal.games.length
                actionHints: [
                    { action: "I.Accept", labelKey: "hints.accept", fallback: "Accept" },
                    { action: "I.ActionOption.L", labelKey: "hints.cycle", fallback: "Cycle" },
                    { action: "I.ActionOption.R", labelKey: "hints.cycle", fallback: "Cycle" }
                ]
                onActivated: index => modal.confirm(index)
                onDpadUnhandled: direction => {
                    if (direction === "left" || direction === "up")
                        zone.cycleSubItem(-1)
                    else if (direction === "right" || direction === "down")
                        zone.cycleSubItem(1)
                }

                CarouselView {
                    id: carousel
                    width: parent.width
                    height: 270
                    model: modal.games
                    currentIndex: zone.currentSubIndex
                    focused: zone.active
                    motionTokens: modal.motionTokens
                    maxVisibleItems: 5
                    cardWidth: 168
                    cardHeight: 210
                    selectedWidth: 204
                    selectedHeight: 248
                    spacing: Theme.spacingM
                    singleItemData: modal.games.length === 1 ? modal.games[0] : null

                    delegate: Item {
                        id: cardDelegate
                        property int index: 0
                        property bool selected: false
                        property bool focused: false
                        property var itemData: null

                        readonly property var game: itemData

                        SlantedImage {
                            id: cardArt
                            anchors.fill: parent
                            skewAngle: 0
                            radius: 18
                            focused: cardDelegate.focused
                            selected: cardDelegate.selected
                            source: cardDelegate.game?.cover ?? ""
                            showGradientOverlay: Boolean(cardDelegate.game)
                            styleTokens: modal.styleTokens
                            motionTokens: modal.motionTokens
                            fallbackText: ""

                            DCommon.DIcon {
                                anchors.centerIn: parent
                                anchors.verticalCenterOffset: -12
                                visible: !cardArt.hasImage
                                name: modal.iconsPadManager && typeof modal.iconsPadManager.resolveUiName === "function"
                                    ? modal.iconsPadManager.resolveUiName("capture_game")
                                    : ""
                                size: 44
                                color: modal.styleTokens ? modal.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
                            }

                            Rectangle {
                                anchors.top: parent.top
                                anchors.right: parent.right
                                anchors.margins: Theme.spacingS
                                radius: 10
                                color: modal.styleTokens ? modal.styleTokens.surfaceColor("chrome", 0.92) : Theme.surfaceContainerHighest
                                implicitWidth: pctLabel.implicitWidth + Theme.spacingS * 2
                                implicitHeight: pctLabel.implicitHeight + 6
                                visible: Boolean(cardDelegate.game)

                                StyledText {
                                    id: pctLabel
                                    anchors.centerIn: parent
                                    text: (cardDelegate.game?.earned ?? 0) + "/" + (cardDelegate.game?.total ?? 0) + " · " + (cardDelegate.game?.completionPercent ?? 0) + "%"
                                    font.pixelSize: 11
                                    font.weight: Font.DemiBold
                                    color: modal.styleTokens ? modal.styleTokens.accentColor : Theme.primary
                                }
                            }

                            Column {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.margins: Theme.spacingM
                                spacing: 2

                                StyledText {
                                    width: parent.width
                                    text: cardDelegate.game?.title ?? ""
                                    elide: Text.ElideRight
                                    font.pixelSize: Theme.fontSizeSmall
                                    font.weight: Font.DemiBold
                                    color: cardArt.hasImage ? "#FFFFFF" : (modal.styleTokens ? modal.styleTokens.onSurfaceColor("card") : Theme.onSurface)
                                }

                                StyledText {
                                    width: parent.width
                                    text: cardDelegate.game?.consoleName ?? ""
                                    elide: Text.ElideRight
                                    font.pixelSize: 11
                                    color: cardArt.hasImage ? "#E0E0E0" : (modal.styleTokens ? modal.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant)
                                }
                            }

                            TapHandler {
                                onTapped: {
                                    if (cardDelegate.selected)
                                        modal.confirm(cardDelegate.index)
                                    else
                                        zone.currentSubIndex = cardDelegate.index
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
