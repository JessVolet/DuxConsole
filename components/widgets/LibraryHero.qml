pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Widgets
import "../primitives/glyphs"
import "../primitives/surfaces"

// Upper-left hero showcase for LibraryScreen (visual only, non-focusable).
// Displays hero_path (falling back to dimmed cover_path or themed placeholder),
// bottom gradient metadata, and a discrete active-filter pill with LT/RT glyphs.
SlantedSurface {
    id: hero

    property var game: null
    property int activeSessionGameId: 0
    property bool launching: false
    property int launchingGameId: 0
    property string filterLabel: ""
    property var iconsPadManager: null
    property var i18n: null

    role: "card"
    skewAngle: 0
    radius: 24
    surfaceOpacity: 0.72
    clip: true

    readonly property int gameId: Number(game?.gameId ?? 0)
    readonly property string heroSrc: String(game?.heroPath ?? "")
    readonly property string coverSrc: String(game?.coverPath ?? "")
    readonly property string imagePath: heroSrc !== "" ? heroSrc : coverSrc
    readonly property bool usingCoverFallback: heroSrc === "" && coverSrc !== ""
    readonly property bool isPlaying: gameId > 0 && gameId === activeSessionGameId
    readonly property bool isLaunching: launching && gameId > 0 && gameId === launchingGameId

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

    readonly property int animMs: motionTokens ? motionTokens.duration(180) : 180
    readonly property int animCurve: motionTokens ? motionTokens.curveType("OutCubic") : Easing.OutCubic

    onGameIdChanged: {
        if (animMs > 0 && artImage.status === Image.Ready) {
            heroFade.stop()
            heroFade.from = 0.25
            heroFade.to = hero.usingCoverFallback ? 0.42 : 0.92
            heroFade.start()
        }
    }

    NumberAnimation {
        id: heroFade
        target: artImage
        property: "opacity"
        duration: hero.animMs
        easing.type: hero.animCurve
    }

    // Background art
    Image {
        id: artImage
        anchors.fill: parent
        source: hero._toFileUrl(hero.imagePath)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        opacity: status === Image.Ready ? (hero.usingCoverFallback ? 0.42 : 0.92) : 0.0

        Behavior on opacity {
            enabled: hero.animMs > 0
            NumberAnimation { duration: hero.animMs; easing.type: hero.animCurve }
        }
    }

    // Fallback themed backdrop when no local art exists
    Rectangle {
        anchors.fill: parent
        visible: artImage.status !== Image.Ready
        gradient: Gradient {
            GradientStop { position: 0.0; color: hero.styleTokens ? hero.styleTokens.m3SurfaceHighest : Theme.surfaceContainerHighest }
            GradientStop { position: 1.0; color: hero.styleTokens ? hero.styleTokens.m3SurfaceContainer : Theme.surfaceContainer }
        }
    }

    // Bottom readability gradient
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: parent.height * 0.58
        gradient: Gradient {
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.55; color: Qt.rgba(0, 0, 0, 0.55) }
            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.88) }
        }
    }

    // Top-right filter pill indicator
    StyledRect {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: Theme.spacingL
        height: 36
        width: filterRow.implicitWidth + Theme.spacingM * 2
        radius: height / 2
        color: Qt.rgba(0, 0, 0, 0.55)
        border.color: hero.styleTokens ? hero.styleTokens.m3OutlineVariant : Theme.outlineVariant
        border.width: 1

        Row {
            id: filterRow
            anchors.centerIn: parent
            spacing: Theme.spacingS

            InputGlyph {
                anchors.verticalCenter: parent.verticalCenter
                visible: hero.iconsPadManager !== null
                iconsPadManager: hero.iconsPadManager
                styleTokens: hero.styleTokens
                action: "I.Select"
                iconSize: 18
                badgeSize: 24
                keyHeight: 22
            }

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: hero.filterLabel
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.DemiBold
                color: "#F8FAFC"
            }
        }
    }

    // Bottom game metadata
    Column {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Theme.spacingXL
        spacing: Theme.spacingS
        visible: hero.gameId > 0

        StyledText {
            width: parent.width
            text: String(hero.game?.title ?? "")
            font.pixelSize: Theme.fontSizeXLarge + 6
            font.weight: Font.Bold
            color: "#FFFFFF"
            elide: Text.ElideRight
        }

        Row {
            spacing: Theme.spacingS

            StyledRect {
                visible: String(hero.game?.platform || hero.game?.source || "") !== ""
                height: 28
                width: srcText.implicitWidth + Theme.spacingM * 2
                radius: height / 2
                color: hero.styleTokens ? hero.styleTokens.m3Primary : Theme.primary

                StyledText {
                    id: srcText
                    anchors.centerIn: parent
                    text: String(hero.game?.platform || hero.game?.source || "").toUpperCase()
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.Bold
                    color: hero.styleTokens ? hero.styleTokens.m3OnPrimary : Theme.onPrimary
                }
            }

            StyledRect {
                height: 28
                width: ptText.implicitWidth + Theme.spacingM * 2
                radius: height / 2
                color: Qt.rgba(1, 1, 1, 0.14)

                StyledText {
                    id: ptText
                    anchors.centerIn: parent
                    text: hero._formatPlaytime(hero.game?.playtimeSec)
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.Medium
                    color: "#F8FAFC"
                }
            }

            StyledRect {
                height: 28
                width: statusText.implicitWidth + Theme.spacingM * 2
                radius: height / 2
                color: hero.isPlaying || hero.isLaunching
                    ? (hero.styleTokens ? hero.styleTokens.m3Primary : Theme.primary)
                    : Qt.rgba(1, 1, 1, 0.14)

                StyledText {
                    id: statusText
                    anchors.centerIn: parent
                    text: hero.isLaunching
                        ? hero.tr("library.launching", "Launching…")
                        : (hero.isPlaying
                            ? hero.tr("library.playing", "Playing")
                            : (hero.game?.isInstalled
                                ? hero.tr("library.installed", "Installed")
                                : hero.tr("library.not_installed", "Not installed")))
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.DemiBold
                    color: hero.isPlaying || hero.isLaunching
                        ? (hero.styleTokens ? hero.styleTokens.m3OnPrimary : Theme.onPrimary)
                        : "#F8FAFC"
                }
            }
        }
    }
}
