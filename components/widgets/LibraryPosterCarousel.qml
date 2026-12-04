pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Widgets
import "../../core/interaction"
import "../primitives/buttons"

// Bottom horizontal poster carousel bound directly to LibraryService.gamesModel
// (ListModel). D-pad left/right steps selection; up returns focus to actions;
// A launches the selected game directly (or triggers sync in empty state).
FocusZone {
    id: zone

    property var gamesModel: null
    property int currentIndex: 0
    property bool syncing: false
    property bool connected: false
    property var styleTokens: null
    property var motionTokens: null
    property var i18n: null
    property Item upTarget: null

    readonly property int count: gamesModel ? gamesModel.count : 0
    readonly property var selectedGame: (gamesModel && currentIndex >= 0 && currentIndex < gamesModel.count)
        ? gamesModel.get(currentIndex)
        : null

    readonly property real posterWidth: 168
    readonly property real posterHeight: 244
    readonly property real spacing: Theme.spacingM
    readonly property int animMs: motionTokens ? motionTokens.duration(200) : 200
    readonly property int animCurve: motionTokens ? motionTokens.curveType("OutCubic") : Easing.OutCubic

    signal launchRequested(int gameId)
    signal syncRequested()

    function tr(key, fallback) {
        return i18n ? i18n.t(key, fallback) : fallback
    }

    function _toFileUrl(p) {
        if (!p)
            return ""
        if (p.startsWith("file://") || p.startsWith("http://") || p.startsWith("https://") || p.startsWith("qrc:/"))
            return p
        return "file://" + p
    }

    function step(delta) {
        if (count <= 0)
            return
        const next = Math.max(0, Math.min(count - 1, currentIndex + delta))
        if (next !== currentIndex)
            currentIndex = next
    }

    function clampIndex() {
        if (count <= 0)
            currentIndex = 0
        else if (currentIndex >= count)
            currentIndex = count - 1
    }

    implicitHeight: posterHeight + Theme.spacingM
    showFocusRing: false
    subItemCount: 0
    actionHints: count > 0
        ? [
            { action: "I.Accept", labelKey: "library.play", fallback: "Play" },
            { action: "I.ActionOption.L", labelKey: "hints.cycle", fallback: "Cycle game" },
            { action: "I.Select", labelKey: "library.filter_hint", fallback: "Cycle filter" },
            { action: "I.Refuse", labelKey: "hints.back", fallback: "Close" }
        ]
        : [
            { action: "I.Accept", labelKey: "library.sync", fallback: "Sync library" },
            { action: "I.Select", labelKey: "library.filter_hint", fallback: "Cycle filter" }
        ]

    onCountChanged: clampIndex()

    onActivated: {
        if (count <= 0) {
            if (connected && !syncing)
                syncRequested()
            return
        }
        const g = selectedGame
        if (g && g.isInstalled && Number(g.gameId) > 0)
            launchRequested(Number(g.gameId))
        else if (upTarget && typeof upTarget.requestZoneFocus === "function")
            upTarget.requestZoneFocus()
    }

    onDpadUnhandled: direction => {
        if (direction === "left")
            step(-1)
        else if (direction === "right")
            step(1)
        else if (direction === "up" && upTarget && typeof upTarget.requestZoneFocus === "function")
            upTarget.requestZoneFocus()
    }

    // Empty state
    StyledRect {
        anchors.fill: parent
        visible: zone.count === 0
        radius: 20
        color: zone.styleTokens ? zone.styleTokens.m3SurfaceContainer : Theme.surfaceContainer
        border.color: zone.active
            ? (zone.styleTokens ? zone.styleTokens.m3Primary : Theme.primary)
            : (zone.styleTokens ? zone.styleTokens.m3OutlineVariant : Theme.outlineVariant)
        border.width: zone.active ? 2 : 1

        Column {
            anchors.centerIn: parent
            spacing: Theme.spacingM

            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: zone.tr("library.empty", "No games in this filter")
                font.pixelSize: Theme.fontSizeLarge
                font.weight: Font.DemiBold
                color: zone.styleTokens ? zone.styleTokens.m3OnSurface : Theme.onSurface
            }

            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: zone.tr("library.empty_hint", "Sync your library or switch filters with LT / RT")
                font.pixelSize: Theme.fontSizeSmall
                color: zone.styleTokens ? zone.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
            }

            ActionPill {
                anchors.horizontalCenter: parent.horizontalCenter
                primary: true
                highlighted: zone.active
                enabled: !zone.inert && zone.connected && !zone.syncing
                styleTokens: zone.styleTokens
                text: zone.syncing
                    ? zone.tr("library.syncing", "Syncing…")
                    : zone.tr("library.sync", "Sync library")
                onClicked: zone.syncRequested()
            }
        }
    }

    // Horizontal poster list
    ListView {
        id: posterList
        anchors.fill: parent
        visible: zone.count > 0
        orientation: ListView.Horizontal
        spacing: zone.spacing
        clip: true
        model: zone.gamesModel
        currentIndex: zone.currentIndex
        highlightFollowsCurrentItem: true
        highlightMoveDuration: zone.animMs
        preferredHighlightBegin: Math.max(0, (width - zone.posterWidth) / 2)
        preferredHighlightEnd: Math.max(zone.posterWidth, (width + zone.posterWidth) / 2)
        highlightRangeMode: ListView.ApplyRange
        boundsBehavior: Flickable.StopAtBounds

        delegate: StyledRect {
            id: posterTile

            required property int index
            required property int gameId
            required property string title
            required property string coverPath
            required property bool isFavorite
            required property bool isInstalled

            readonly property bool selected: zone.currentIndex === index
            readonly property bool focused: zone.active && selected

            width: zone.posterWidth
            height: zone.posterHeight
            y: selected ? 0 : 8
            scale: selected ? 1.0 : 0.95
            radius: 16
            clip: true
            color: zone.styleTokens ? zone.styleTokens.m3SurfaceContainer : Theme.surfaceContainer
            border.color: focused
                ? (zone.styleTokens ? zone.styleTokens.m3Primary : Theme.primary)
                : (selected
                    ? (zone.styleTokens ? zone.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant)
                    : (zone.styleTokens ? zone.styleTokens.m3OutlineVariant : Theme.outlineVariant))
            border.width: focused ? 3 : (selected ? 2 : 1)

            Behavior on y {
                enabled: zone.animMs > 0
                NumberAnimation { duration: zone.animMs; easing.type: zone.animCurve }
            }

            Behavior on scale {
                enabled: zone.animMs > 0
                NumberAnimation { duration: zone.animMs; easing.type: zone.animCurve }
            }

            Behavior on border.color {
                enabled: zone.animMs > 0
                ColorAnimation { duration: zone.animMs; easing.type: zone.animCurve }
            }

            Image {
                id: coverImg
                anchors.fill: parent
                source: zone._toFileUrl(posterTile.coverPath)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                opacity: status === Image.Ready ? 1.0 : 0.0
            }

            // Placeholder title when no local poster exists
            Column {
                anchors.centerIn: parent
                width: parent.width - Theme.spacingL
                visible: coverImg.status !== Image.Ready
                spacing: Theme.spacingS

                StyledText {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    text: posterTile.title
                    font.pixelSize: Theme.fontSizeMedium
                    font.weight: Font.Bold
                    color: zone.styleTokens ? zone.styleTokens.m3OnSurface : Theme.onSurface
                }
            }

            // Subtle bottom title strip over poster
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 44
                visible: coverImg.status === Image.Ready
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.84) }
                }

                StyledText {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: Theme.spacingS
                    text: posterTile.title
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.DemiBold
                    color: "#FFFFFF"
                    elide: Text.ElideRight
                }
            }

            TapHandler {
                enabled: !zone.inert
                onTapped: {
                    zone.requestZoneFocus()
                    if (zone.currentIndex === posterTile.index && posterTile.isInstalled)
                        zone.launchRequested(posterTile.gameId)
                    else
                        zone.currentIndex = posterTile.index
                }
            }
        }
    }
}
