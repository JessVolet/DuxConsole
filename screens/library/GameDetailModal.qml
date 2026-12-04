pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Widgets
import "../../components/primitives/buttons"
import "../../components/primitives/surfaces"
import "../../components/primitives/text"
import "../../core/interaction"

// Centered TransformSurface modal for LibraryScreen. Queries library.detail on
// open, displays game metadata & optional RetroAchievements/compatibility info,
// and lets the user pick a temporary gamepad_profile_id before launching.
Item {
    id: modal

    property Item sourceItem: null
    property var game: null
    property var detail: null
    property bool detailLoading: false
    property var profiles: []
    property string selectedProfileId: ""
    property bool connected: false
    property bool launching: false
    property var layerManager: null
    property var navigationManager: null
    property var iconsPadManager: null
    property var styleTokens: null
    property var motionTokens: null
    property var i18n: null
    property string layerName: "game-detail"

    readonly property bool isOpen: layerManager ? layerManager.isLayerActive(layerName) : false
    readonly property bool transformActive: isOpen || transition.progress > 0
    readonly property real targetWidth: Math.min(680, Math.max(360, modal.width - 64))
    readonly property real targetHeight: Math.min(
        Math.max(280, modal.height - 64),
        content.implicitHeight + transition.contentPadding * 2
    )

    readonly property int gameId: Number(game?.gameId ?? detail?.id ?? detail?.game_id ?? 0)
    readonly property bool canLaunch: connected && gameId > 0 && Boolean(game?.isInstalled ?? detail?.is_installed ?? false) && !launching
    readonly property var profileOptions: [""].concat(Array.isArray(profiles) ? profiles.map(p => String(p)).filter(Boolean) : [])

    property int focusedRow: 0 // 0 = profile selector, 1 = play button

    signal profileSelected(string profileId)
    signal launchRequested(int gameId, string profileId)

    function tr(key, fallback) {
        return i18n ? i18n.t(key, fallback) : fallback
    }

    function _formatPlaytime(sec) {
        const total = Math.max(0, Math.floor(Number(sec ?? 0)))
        if (total < 60)
            return total > 0 ? "< 1m" : "0m"
        const mins = Math.floor(total / 60)
        const hours = Math.floor(mins / 60)
        const rem = mins % 60
        if (hours > 0)
            return rem > 0 ? `${hours}h ${rem}m` : `${hours}h`
        return `${mins}m`
    }

    function _cycleProfile(delta) {
        const opts = profileOptions
        if (opts.length <= 1)
            return
        const idx = opts.indexOf(selectedProfileId)
        const base = idx >= 0 ? idx : 0
        const next = opts[(base + delta + opts.length) % opts.length]
        selectedProfileId = next
        profileSelected(next)
    }

    function _raSummary() {
        const ra = detail?.ra_progress ?? detail?.retroachievements ?? null
        if (!ra || typeof ra !== "object")
            return ""
        const earned = Number(ra.earned ?? ra.unlocked ?? 0)
        const total = Number(ra.total ?? ra.count ?? 0)
        if (total <= 0)
            return ""
        return `${earned} / ${total}`
    }

    function ensureModalFocus() {
        if (isOpen && transition.contentReady)
            navigationManager?.ensureFocus(layerName)
    }

    anchors.fill: parent
    visible: transformActive
    z: 160

    onIsOpenChanged: {
        if (isOpen)
            focusedRow = 0
    }

    onVisibleChanged: {
        if (visible)
            Qt.callLater(modal.ensureModalFocus)
    }

    Connections {
        target: transition
        function onContentReadyChanged() {
            if (transition.contentReady)
                Qt.callLater(modal.ensureModalFocus)
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: modal.isOpen
        onClicked: modal.layerManager?.pop()

        Rectangle {
            anchors.fill: parent
            radius: Theme.cornerRadius
            color: modal.styleTokens ? modal.styleTokens.scrimColor(1.2) : Qt.rgba(0, 0, 0, 0.72)
            opacity: modal.isOpen ? 1.0 : 0.0

            Behavior on opacity {
                enabled: modal.motionTokens ? modal.motionTokens.fadeInDuration > 0 : true
                NumberAnimation {
                    duration: modal.motionTokens ? modal.motionTokens.fadeInDuration : 160
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    TransformSurface {
        id: transition
        sourceItem: modal.sourceItem
        expanded: modal.isOpen
        motionTokens: modal.motionTokens
        styleTokens: modal.styleTokens
        shape: "rounded"
        expandedSize: Qt.size(modal.targetWidth, modal.targetHeight)
        explicitTargetRect: Qt.rect(
            Math.max(24, (modal.width - modal.targetWidth) / 2),
            Math.max(24, (modal.height - modal.targetHeight) / 2),
            modal.targetWidth,
            modal.targetHeight
        )

        Column {
            id: content
            width: parent ? parent.width : (modal.targetWidth - transition.contentPadding * 2)
            spacing: Theme.spacingM
            opacity: transition.contentOpacity

            SectionTitle {
                width: parent.width
                title: String(modal.detail?.title ?? modal.game?.title ?? modal.tr("library.detail_title", "Game details"))
                subtitle: {
                    const src = String(modal.detail?.platform ?? modal.detail?.source ?? modal.game?.platform ?? modal.game?.source ?? "").toUpperCase()
                    const inst = (modal.game?.isInstalled ?? modal.detail?.is_installed ?? false)
                        ? modal.tr("library.installed", "Installed")
                        : modal.tr("library.not_installed", "Not installed")
                    return src !== "" ? `${src} · ${inst}` : inst
                }
                titleSize: Theme.fontSizeXLarge
                styleTokens: modal.styleTokens
            }

            // Metadata summary
            StyledRect {
                width: parent.width
                implicitHeight: metaCol.implicitHeight + Theme.spacingM * 2
                radius: Theme.cornerRadius
                color: modal.styleTokens ? modal.styleTokens.m3SurfaceContainer : Theme.surfaceContainer
                border.color: modal.styleTokens ? modal.styleTokens.m3OutlineVariant : Theme.outlineVariant
                border.width: 1

                Column {
                    id: metaCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Theme.spacingM
                    spacing: Theme.spacingS

                    Row {
                        width: parent.width
                        StyledText {
                            width: parent.width * 0.5
                            text: modal.tr("library.playtime", "Playtime")
                            font.pixelSize: Theme.fontSizeMedium
                            color: modal.styleTokens ? modal.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
                        }
                        StyledText {
                            width: parent.width * 0.5
                            horizontalAlignment: Text.AlignRight
                            text: modal._formatPlaytime(modal.detail?.playtime_sec ?? modal.game?.playtimeSec ?? 0)
                            font.pixelSize: Theme.fontSizeMedium
                            font.weight: Font.DemiBold
                            color: modal.styleTokens ? modal.styleTokens.m3OnSurface : Theme.onSurface
                        }
                    }

                    Row {
                        width: parent.width
                        visible: modal._raSummary() !== ""
                        StyledText {
                            width: parent.width * 0.55
                            text: modal.tr("library.ra_progress", "RetroAchievements progress")
                            font.pixelSize: Theme.fontSizeMedium
                            color: modal.styleTokens ? modal.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
                        }
                        StyledText {
                            width: parent.width * 0.45
                            horizontalAlignment: Text.AlignRight
                            text: modal._raSummary()
                            font.pixelSize: Theme.fontSizeMedium
                            font.weight: Font.DemiBold
                            color: modal.styleTokens ? modal.styleTokens.m3Primary : Theme.primary
                        }
                    }

                    Row {
                        width: parent.width
                        visible: String(modal.detail?.compatibility ?? "") !== ""
                        StyledText {
                            width: parent.width * 0.5
                            text: "Compatibility"
                            font.pixelSize: Theme.fontSizeMedium
                            color: modal.styleTokens ? modal.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
                        }
                        StyledText {
                            width: parent.width * 0.5
                            horizontalAlignment: Text.AlignRight
                            text: String(modal.detail?.compatibility ?? "")
                            font.pixelSize: Theme.fontSizeMedium
                            font.weight: Font.DemiBold
                            color: modal.styleTokens ? modal.styleTokens.m3OnSurface : Theme.onSurface
                        }
                    }
                }
            }

            FocusZone {
                id: modalZone
                width: parent.width
                height: controlsCol.implicitHeight
                zoneId: "game-detail-controls"
                layerName: modal.layerName
                layerManager: modal.layerManager
                navigationManager: modal.navigationManager
                defaultFocus: true
                showFocusRing: false
                enabled: transition.contentReady
                subItemCount: 3
                currentSubIndex: 1
                wrapSubItems: true
                actionHints: modal.focusedRow === 0
                    ? [
                        { action: "I.Dpad.Left", labelKey: "hints.cycle", fallback: "Cycle profile" },
                        { action: "I.Accept", labelKey: "hints.accept", fallback: "Next" },
                        { action: "I.Refuse", labelKey: "hints.back", fallback: "Back" }
                    ]
                    : [
                        { action: "I.Accept", labelKey: "library.play", fallback: "Play" },
                        { action: "I.Refuse", labelKey: "hints.back", fallback: "Back" }
                    ]

                onActivated: {
                    if (modal.focusedRow === 0)
                        modal._cycleProfile(1)
                    else if (modal.focusedRow === 1 && modal.canLaunch)
                        modal.launchRequested(modal.gameId, modal.selectedProfileId)
                }

                onSubItemCycled: (_, delta) => {
                    currentSubIndex = 1
                    if (modal.focusedRow === 0)
                        modal._cycleProfile(delta)
                }

                onDpadUnhandled: direction => {
                    if (direction === "up")
                        modal.focusedRow = 0
                    else if (direction === "down")
                        modal.focusedRow = 1
                    else if (direction === "left" && modal.focusedRow === 0)
                        modal._cycleProfile(-1)
                    else if (direction === "right" && modal.focusedRow === 0)
                        modal._cycleProfile(1)
                }

                Column {
                    id: controlsCol
                    width: parent.width
                    spacing: Theme.spacingM

                    // Temporary gamepad profile selector
                    StyledRect {
                        width: parent.width
                        height: 62
                        radius: Theme.cornerRadius
                        color: modalZone.active && modal.focusedRow === 0
                            ? (modal.styleTokens ? modal.styleTokens.m3SurfaceHighest : Theme.surfaceContainerHighest)
                            : (modal.styleTokens ? modal.styleTokens.m3SurfaceContainer : Theme.surfaceContainer)
                        border.color: modalZone.active && modal.focusedRow === 0
                            ? (modal.styleTokens ? modal.styleTokens.m3Primary : Theme.primary)
                            : (modal.styleTokens ? modal.styleTokens.m3OutlineVariant : Theme.outlineVariant)
                        border.width: modalZone.active && modal.focusedRow === 0 ? 2 : 1

                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: Theme.spacingL
                            anchors.rightMargin: Theme.spacingL
                            spacing: Theme.spacingM

                            StyledText {
                                width: Math.max(140, parent.width - profileRow.width - Theme.spacingM)
                                anchors.verticalCenter: parent.verticalCenter
                                text: modal.tr("library.profile_label", "Temporary gamepad profile")
                                font.pixelSize: Theme.fontSizeMedium
                                font.weight: Font.DemiBold
                                color: modal.styleTokens ? modal.styleTokens.m3OnSurface : Theme.onSurface
                                elide: Text.ElideRight
                            }

                            Row {
                                id: profileRow
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: Theme.spacingXS

                                ActionPill {
                                    width: 36
                                    height: 36
                                    text: "‹"
                                    styleTokens: modal.styleTokens
                                    enabled: modal.isOpen && modal.profileOptions.length > 1
                                    onClicked: {
                                        modalZone.requestZoneFocus()
                                        modal.focusedRow = 0
                                        modal._cycleProfile(-1)
                                    }
                                }

                                ActionPill {
                                    height: 36
                                    width: Math.max(130, Math.min(200, profMetrics.width + Theme.spacingL * 2))
                                    text: modal.selectedProfileId !== ""
                                        ? modal.selectedProfileId
                                        : modal.tr("library.profile_default", "Default / None")
                                    highlighted: modalZone.active && modal.focusedRow === 0
                                    styleTokens: modal.styleTokens
                                    enabled: modal.isOpen && modal.profileOptions.length > 1
                                    onClicked: {
                                        modalZone.requestZoneFocus()
                                        modal.focusedRow = 0
                                        modal._cycleProfile(1)
                                    }

                                    TextMetrics {
                                        id: profMetrics
                                        font.pixelSize: Theme.fontSizeMedium
                                        text: modal.selectedProfileId !== ""
                                            ? modal.selectedProfileId
                                            : modal.tr("library.profile_default", "Default / None")
                                    }
                                }

                                ActionPill {
                                    width: 36
                                    height: 36
                                    text: "›"
                                    styleTokens: modal.styleTokens
                                    enabled: modal.isOpen && modal.profileOptions.length > 1
                                    onClicked: {
                                        modalZone.requestZoneFocus()
                                        modal.focusedRow = 0
                                        modal._cycleProfile(1)
                                    }
                                }
                            }
                        }
                    }

                    // Play button
                    ActionPill {
                        width: parent.width
                        height: 50
                        primary: true
                        highlighted: modalZone.active && modal.focusedRow === 1
                        enabled: modal.isOpen && modal.canLaunch
                        styleTokens: modal.styleTokens
                        iconsPadManager: modal.iconsPadManager
                        glyphAction: modalZone.active && modal.focusedRow === 1 ? "I.Accept" : ""
                        text: modal.launching
                            ? modal.tr("library.launching", "Launching…")
                            : modal.tr("library.play", "Play")
                        onClicked: {
                            modalZone.requestZoneFocus()
                            modal.focusedRow = 1
                            if (modal.canLaunch)
                                modal.launchRequested(modal.gameId, modal.selectedProfileId)
                        }
                    }
                }
            }
        }
    }
}
