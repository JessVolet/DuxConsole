pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets as DCommon
import "../primitives/meters"
import "../primitives/surfaces"

// Vertical achievement metadata card placed below the game cover on the left
// column: badge icon, title, unlock/pin status, description, points and progress.
SlantedSurface {
    id: panel

    property var achievement: null
    property var game: null
    property bool pinned: false
    property bool connected: true
    property string lastError: ""
    property var iconsPadManager: null
    property var i18n: null

    readonly property bool unlocked: achievement?.unlocked === true
    readonly property string badgeUrl: achievement?.icon ?? ""

    function tr(key, fallback) {
        return i18n ? i18n.t(key, fallback) : fallback
    }

    role: "card"
    skewAngle: 0
    radius: 24
    surfaceOpacity: 0.72

    Column {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Theme.spacingL
        spacing: Theme.spacingM

        RowLayout {
            width: parent.width
            spacing: Theme.spacingM

            SlantedSurface {
                Layout.preferredWidth: 64
                Layout.preferredHeight: 64
                Layout.alignment: Qt.AlignTop
                role: "card"
                skewAngle: 0
                radius: 14
                surfaceOpacity: 0.9
                selected: panel.unlocked
                styleTokens: panel.styleTokens
                motionTokens: panel.motionTokens

                Image {
                    id: badge
                    anchors.fill: parent
                    anchors.margins: 6
                    source: panel.badgeUrl
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    cache: true
                    smooth: true
                    opacity: panel.unlocked ? 1.0 : 0.45
                    visible: panel.badgeUrl !== "" && status === Image.Ready
                }

                DCommon.DIcon {
                    anchors.centerIn: parent
                    visible: badge.status !== Image.Ready
                    name: panel.iconsPadManager && typeof panel.iconsPadManager.resolveUiName === "function"
                        ? panel.iconsPadManager.resolveUiName("achievements")
                        : ""
                    size: 28
                    color: panel.unlocked
                        ? (panel.styleTokens ? panel.styleTokens.accentColor : Theme.primary)
                        : (panel.styleTokens ? panel.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant)
                }
            }

            Column {
                Layout.fillWidth: true
                spacing: Theme.spacingXS

                StyledText {
                    width: parent.width
                    text: panel.achievement
                        ? panel.achievement.title
                        : (!panel.connected
                            ? panel.tr("achievements.daemon_unavailable", "dconsole unavailable")
                            : panel.tr("achievements.empty", "No achievements"))
                    font.pixelSize: Theme.fontSizeLarge
                    font.weight: Font.Bold
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    color: panel.styleTokens ? panel.styleTokens.onSurfaceColor("card") : Theme.onSurface
                }

                Flow {
                    width: parent.width
                    spacing: Theme.spacingS
                    visible: Boolean(panel.achievement)

                    Rectangle {
                        radius: 10
                        color: panel.unlocked
                            ? (panel.styleTokens ? panel.styleTokens.accentColor : Theme.primary)
                            : (panel.styleTokens ? panel.styleTokens.m3SurfaceHigh : Theme.surfaceContainerHigh)
                        implicitWidth: statusLabel.implicitWidth + Theme.spacingM * 1.5
                        implicitHeight: statusLabel.implicitHeight + 6

                        StyledText {
                            id: statusLabel
                            anchors.centerIn: parent
                            text: panel.unlocked
                                ? (panel.achievement?.hardcore === true
                                    ? panel.tr("achievements.hardcore", "Hardcore")
                                    : panel.tr("achievements.unlocked", "Unlocked"))
                                : panel.tr("achievements.locked", "Locked")
                            font.pixelSize: Theme.fontSizeSmall
                            font.weight: Font.DemiBold
                            color: panel.unlocked
                                ? (panel.styleTokens ? panel.styleTokens.m3OnPrimary : Theme.onPrimary)
                                : (panel.styleTokens ? panel.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant)
                        }
                    }

                    Rectangle {
                        visible: panel.pinned
                        radius: 10
                        color: panel.styleTokens ? panel.styleTokens.m3SecondaryContainer : Theme.secondaryContainer
                        implicitWidth: pinLabel.implicitWidth + Theme.spacingM * 1.5
                        implicitHeight: pinLabel.implicitHeight + 6

                        StyledText {
                            id: pinLabel
                            anchors.centerIn: parent
                            text: panel.tr("achievements.pinned", "Pinned")
                            font.pixelSize: Theme.fontSizeSmall
                            font.weight: Font.DemiBold
                            color: panel.styleTokens ? panel.styleTokens.m3OnSecondaryContainer : Theme.onSecondaryContainer
                        }
                    }
                }
            }
        }

        StyledText {
            width: parent.width
            text: panel.achievement?.description ?? (panel.lastError !== "" ? panel.lastError : "")
            font.pixelSize: Theme.fontSizeMedium
            wrapMode: Text.Wrap
            maximumLineCount: 4
            elide: Text.ElideRight
            color: panel.styleTokens ? panel.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
        }

        StyledText {
            width: parent.width
            visible: Boolean(panel.achievement)
            wrapMode: Text.Wrap
            text: [
                (panel.achievement?.points ?? 0) + " " + panel.tr("achievements.points", "pts"),
                panel.achievement?.type ? panel.achievement.type : "",
                panel.achievement?.earnedDate ? panel.tr("achievements.earned_on", "Earned") + ": " + panel.achievement.earnedDate : ""
            ].filter(p => p !== "").join(" · ")
            font.pixelSize: Theme.fontSizeSmall
            color: panel.styleTokens ? panel.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
        }

        RowLayout {
            width: parent.width
            spacing: Theme.spacingM
            visible: Boolean(panel.game)

            StyledText {
                text: (panel.game?.earned ?? 0) + " / " + (panel.game?.total ?? 0) + " (" + (panel.game?.completionPercent ?? 0) + "%)"
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.DemiBold
                color: panel.styleTokens ? panel.styleTokens.onSurfaceColor("card") : Theme.onSurface
            }

            ValueMeter {
                Layout.fillWidth: true
                Layout.preferredHeight: 8
                maximum: Math.max(1, panel.game?.total ?? 1)
                value: panel.game?.earned ?? 0
                label: panel.tr("achievements.progress", "Progress")
                styleTokens: panel.styleTokens
                motionTokens: panel.motionTokens
            }
        }
    }
}
