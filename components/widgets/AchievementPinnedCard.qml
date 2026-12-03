pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets as DCommon
import "../primitives/meters"
import "../primitives/surfaces"
import "../primitives/text"

// Compact Home card showing the user's pinned achievement to complete.
SlantedSurface {
    id: card

    property var pinnedAchievement: null
    property var iconsPadManager: null
    property var i18n: null

    readonly property bool unlocked: pinnedAchievement?.unlocked === true
    readonly property string badgeUrl: pinnedAchievement?.icon ?? ""

    function tr(key, fallback) {
        return i18n ? i18n.t(key, fallback) : fallback
    }

    role: "card"
    skewAngle: 0
    radius: 20
    surfaceOpacity: 0.78
    implicitWidth: 340
    implicitHeight: 116

    RowLayout {
        anchors.fill: parent
        anchors.margins: Theme.spacingM
        spacing: Theme.spacingM

        SlantedSurface {
            Layout.preferredWidth: 64
            Layout.preferredHeight: 64
            role: "card"
            skewAngle: 0
            radius: 14
            surfaceOpacity: 0.9
            selected: card.unlocked
            styleTokens: card.styleTokens
            motionTokens: card.motionTokens

            Image {
                id: badge
                anchors.fill: parent
                anchors.margins: 6
                source: card.badgeUrl
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                cache: true
                smooth: true
                opacity: card.unlocked ? 1.0 : 0.6
                visible: card.badgeUrl !== "" && status === Image.Ready
            }

            DCommon.DIcon {
                anchors.centerIn: parent
                visible: badge.status !== Image.Ready
                name: card.iconsPadManager && typeof card.iconsPadManager.resolveUiName === "function"
                    ? card.iconsPadManager.resolveUiName("achievements")
                    : ""
                size: 26
                color: card.styleTokens ? card.styleTokens.accentColor : Theme.primary
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 2

            StyledText {
                Layout.fillWidth: true
                text: card.tr("achievements.pinned_goal", "Pinned achievement")
                font.pixelSize: 11
                font.weight: Font.DemiBold
                color: card.styleTokens ? card.styleTokens.accentColor : Theme.primary
            }

            StyledText {
                Layout.fillWidth: true
                text: card.pinnedAchievement?.title ?? ""
                elide: Text.ElideRight
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.DemiBold
                color: card.styleTokens ? card.styleTokens.onSurfaceColor("card") : Theme.onSurface
            }

            StyledText {
                Layout.fillWidth: true
                text: card.pinnedAchievement?.gameTitle ?? ""
                elide: Text.ElideRight
                font.pixelSize: Theme.fontSizeSmall
                color: card.styleTokens ? card.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
            }

            ValueMeter {
                Layout.fillWidth: true
                Layout.preferredHeight: 6
                visible: Number(card.pinnedAchievement?.total ?? 0) > 0
                maximum: Math.max(1, Number(card.pinnedAchievement?.total ?? 1))
                value: Number(card.pinnedAchievement?.earned ?? 0)
                label: card.tr("achievements.progress", "Progress")
                styleTokens: card.styleTokens
                motionTokens: card.motionTokens
            }
        }
    }
}
