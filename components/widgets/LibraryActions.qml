pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import "../../core/interaction"
import "../primitives/buttons"

// Vertical game actions FocusZone for LibraryScreen (Play, Favorite, Details, Sync).
// Uses ActionPill (AbstractButton) with D-pad up/down internal navigation and
// transfers focus down to the poster carousel at the bottom edge.
FocusZone {
    id: zone

    property var game: null
    property bool connected: false
    property bool syncing: false
    property bool launching: false
    property var styleTokens: null
    property var iconsPadManager: null
    property var i18n: null
    property Item downTarget: null

    property int focusedIndex: 0

    signal playRequested()
    signal favoriteRequested()
    signal detailsRequested()
    signal syncRequested()

    readonly property bool hasGame: Number(game?.gameId ?? 0) > 0
    readonly property bool isFavorite: Boolean(game?.isFavorite)
    readonly property bool canPlay: connected && hasGame && Boolean(game?.isInstalled) && !launching

    function tr(key, fallback) {
        return i18n ? i18n.t(key, fallback) : fallback
    }

    function step(delta) {
        const next = focusedIndex + delta
        if (next < 0 || next > 3)
            return false
        focusedIndex = next
        return true
    }

    function _invoke(idx) {
        if (idx === 0 && canPlay)
            playRequested()
        else if (idx === 1 && connected && hasGame)
            favoriteRequested()
        else if (idx === 2 && hasGame)
            detailsRequested()
        else if (idx === 3 && connected && !syncing)
            syncRequested()
    }

    implicitHeight: col.implicitHeight
    showFocusRing: false
    subItemCount: 0
    actionHints: [
        { action: "I.Accept", labelKey: "hints.accept", fallback: "Select" },
        { action: "I.ActionOption.L", labelKey: "hints.cycle", fallback: "Cycle game" },
        { action: "I.Select", labelKey: "library.filter_hint", fallback: "Cycle filter" },
        { action: "I.Refuse", labelKey: "hints.back", fallback: "Close" }
    ]

    onActivated: _invoke(focusedIndex)
    onDpadUnhandled: direction => {
        if (direction === "up") {
            if (focusedIndex > 0)
                focusedIndex--
        } else if (direction === "down") {
            if (focusedIndex < 3)
                focusedIndex++
            else if (downTarget && typeof downTarget.requestZoneFocus === "function")
                downTarget.requestZoneFocus()
        }
    }

    Column {
        id: col
        width: parent.width
        spacing: Theme.spacingM

        ActionPill {
            width: parent.width
            height: 52
            primary: true
            highlighted: zone.active && zone.focusedIndex === 0
            enabled: !zone.inert && zone.canPlay
            styleTokens: zone.styleTokens
            iconsPadManager: zone.iconsPadManager
            glyphAction: zone.active && zone.focusedIndex === 0 ? "I.Accept" : ""
            text: zone.launching
                ? zone.tr("library.launching", "Launching…")
                : zone.tr("library.play", "Play")
            onClicked: {
                zone.requestZoneFocus()
                zone.focusedIndex = 0
                zone._invoke(0)
            }
        }

        ActionPill {
            width: parent.width
            height: 48
            highlighted: zone.active && zone.focusedIndex === 1
            enabled: !zone.inert && zone.connected && zone.hasGame
            styleTokens: zone.styleTokens
            text: zone.isFavorite
                ? zone.tr("library.favorite_remove", "Unfavorite")
                : zone.tr("library.favorite_add", "Favorite")
            onClicked: {
                zone.requestZoneFocus()
                zone.focusedIndex = 1
                zone._invoke(1)
            }
        }

        ActionPill {
            width: parent.width
            height: 48
            highlighted: zone.active && zone.focusedIndex === 2
            enabled: !zone.inert && zone.hasGame
            styleTokens: zone.styleTokens
            text: zone.tr("library.details", "Details & Profile")
            onClicked: {
                zone.requestZoneFocus()
                zone.focusedIndex = 2
                zone._invoke(2)
            }
        }

        ActionPill {
            width: parent.width
            height: 44
            highlighted: zone.active && zone.focusedIndex === 3
            enabled: !zone.inert && zone.connected && !zone.syncing
            styleTokens: zone.styleTokens
            text: zone.syncing
                ? zone.tr("library.syncing", "Syncing…")
                : zone.tr("library.sync", "Sync library")
            onClicked: {
                zone.requestZoneFocus()
                zone.focusedIndex = 3
                zone._invoke(3)
            }
        }
    }
}
