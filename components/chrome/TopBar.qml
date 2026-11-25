pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import qs.Common
import qs.Widgets
import qs.Services as DmsServices
import qs.DCommon.Widgets as DCommon
import "../primitives/glyphs"

Item {
    id: bar

    property var styleTokens: null
    property var motionTokens: null
    property var i18n: null
    property var iconsPadManager: null
    property var screens: []
    property int currentIndex: 0
    property bool tabControlsEnabled: true

    signal slideRequested(string slideId)

    // Estados visuales para Guide / Start (sin acciones nuevas)
    property string guideState: "idle"
    property real guideProgress: 0.0
    property string startState: "idle"
    property real startProgress: 0.0

    // Datos opcionales de mando / perfil (sin inventar porcentajes)
    property bool gamepadConnected: false
    property real gamepadBattery: -1
    property string profileName: ""

    readonly property int animDuration: motionTokens ? motionTokens.durationFast : 120
    readonly property int animEasing: motionTokens ? motionTokens.easingSnappy : Easing.OutCubic

    // Superficies sólidas y opacas (sin blur ni transparencia en las cápsulas)
    readonly property color pillBg: {
        const c = styleTokens ? styleTokens.surfaceColor("chrome") : Theme.surfaceContainerHigh
        return Qt.rgba(c.r, c.g, c.b, 1.0)
    }
    readonly property color pillBorder: styleTokens ? styleTokens.borderColor("chrome") : Theme.outlineVariant
    readonly property color fgColor: styleTokens ? styleTokens.onSurfaceColor("chrome") : (Theme.surfaceText ?? "#F2F4F8")
    readonly property color mutedFg: styleTokens
        ? (styleTokens.m3OnSurfaceVariant ?? styleTokens.onSurfaceColor("chrome"))
        : (Theme.onSurfaceVariant ?? Theme.surfaceVariantText ?? "#9CA3AF")
    readonly property color accentColor: styleTokens ? styleTokens.accentColor : Theme.primary
    readonly property url profileImage: typeof DmsServices.PortalService !== "undefined" ? DmsServices.PortalService.profileImageUrl : ""
    readonly property string clockFormat: typeof SettingsData !== "undefined" ? SettingsData.getEffectiveTimeFormat() : "HH:mm"
    readonly property color profileBg: styleTokens ? styleTokens.m3SecondaryContainer : (Theme.secondaryContainer ?? Theme.surfaceContainerHigh)
    readonly property color profileText: styleTokens ? styleTokens.m3OnSecondaryContainer : (Theme.onSecondaryContainer ?? Theme.onPrimary ?? fgColor)
    readonly property color profileBorder: styleTokens ? styleTokens.m3OutlineVariant : (Theme.outlineVariant ?? Theme.outline ?? pillBorder)

    readonly property string deviceBatteryText: {
        const dev = UPower.displayDevice
        if (!dev || !dev.ready || !dev.isPresent)
            return "--"
        if (!dev.isLaptopBattery)
            return "AC"
        return Math.round(dev.percentage * 100) + "%"
    }

    readonly property string gamepadBatteryText: {
        if (!gamepadConnected || gamepadBattery < 0)
            return "--"
        return Math.round(gamepadBattery * 100) + "%"
    }

    readonly property string resolvedProfile: profileName !== ""
        ? profileName
        : (i18n ? i18n.t("topbar.profile_fallback", "Console") : "Console")

    implicitHeight: 58

    SystemClock {
        id: sysClock
        precision: (typeof SettingsData !== "undefined" && SettingsData.showSeconds)
            ? SystemClock.Seconds
            : SystemClock.Minutes
    }

    // Bloque 1: Brand (izquierda) — cápsula independiente ajustada al contenido
    Rectangle {
        id: brandPill
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: brandRow.implicitWidth + Theme.spacingL * 2.2
        height: 54
        radius: height / 2
        color: bar.pillBg
        border.width: 1
        border.color: bar.pillBorder

        RowLayout {
            id: brandRow
            anchors.centerIn: parent
            spacing: Theme.spacingM

            // Círculo oscuro con logo + anillo circular de progreso Guide
            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 38
                implicitHeight: 38
                radius: 19
                color: "#14161D"

                CircularProgressGlyph {
                    anchors.centerIn: parent
                    ringSize: 38
                    progressState: bar.guideState
                    progress: bar.guideProgress
                    styleTokens: bar.styleTokens
                    motionTokens: bar.motionTokens
                    centerIcon: Qt.resolvedUrl("../../assets/dux-logo.svg")
                }
            }

            InputGlyph {
                Layout.alignment: Qt.AlignVCenter
                iconsPadManager: bar.iconsPadManager
                styleTokens: bar.styleTokens
                action: "I.Guide"
            }

            Column {
                Layout.alignment: Qt.AlignVCenter
                spacing: 0

                StyledText {
                    text: "DUXSHELL"
                    font.pixelSize: Theme.fontSizeLarge
                    font.weight: Font.Bold
                    color: bar.fgColor
                }

                StyledText {
                    text: "CONSOLE"
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.5
                    color: bar.mutedFg
                }
            }
        }
    }

    // Bloque 2: Navigation (centro) — LB/RB fuera + cápsula central independiente
    RowLayout {
        id: navBlock
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spacingM
        // Evita solapamiento con Brand y Status en resoluciones reducidas
        readonly property real availableCenterWidth: Math.max(
            120,
            bar.width - brandPill.width - statusPill.width - Theme.spacingL * 2
        )
        scale: implicitWidth > availableCenterWidth ? availableCenterWidth / implicitWidth : 1.0

        InputGlyph {
            Layout.alignment: Qt.AlignVCenter
            iconsPadManager: bar.iconsPadManager
            styleTokens: bar.styleTokens
            action: "I.ActionSlide.L"
        }

        Rectangle {
            id: navPill
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: navTabsRow.implicitWidth + Theme.spacingM * 1.5
            implicitHeight: 52
            radius: height / 2
            color: bar.pillBg
            border.width: 1
            border.color: bar.pillBorder

            Row {
                id: navTabsRow
                anchors.centerIn: parent
                spacing: 6

                Repeater {
                    model: bar.screens
                    delegate: Rectangle {
                        id: tab
                        required property int index
                        required property var modelData
                        readonly property bool isCurrent: index === bar.currentIndex

                        implicitWidth: tabLabel.implicitWidth + Theme.spacingL * 1.8
                        height: 38
                        radius: height / 2
                        color: isCurrent ? bar.accentColor : "transparent"

                        Accessible.role: Accessible.Button
                        Accessible.name: tabLabel.text
                        Accessible.selected: isCurrent
                        Accessible.ignored: !visible || !bar.tabControlsEnabled
                        Accessible.onPressAction: {
                            if (bar.tabControlsEnabled)
                                bar.slideRequested(tab.modelData.id)
                        }

                        TapHandler {
                            enabled: bar.tabControlsEnabled
                            onTapped: bar.slideRequested(tab.modelData.id)
                        }

                        Behavior on color {
                            ColorAnimation { duration: bar.animDuration; easing.type: bar.animEasing }
                        }

                        StyledText {
                            id: tabLabel
                            anchors.centerIn: parent
                            text: bar.i18n
                                  ? bar.i18n.t(tab.modelData.labelKey ?? "", tab.modelData.id ?? "")
                                  : (tab.modelData.id ?? "")
                            font.pixelSize: Theme.fontSizeMedium + 1
                            font.weight: tab.isCurrent ? Font.Bold : Font.Medium
                            color: tab.isCurrent ? (bar.styleTokens ? bar.styleTokens.m3OnPrimary : Theme.onPrimary) : bar.fgColor
                        }
                    }
                }
            }
        }

        InputGlyph {
            Layout.alignment: Qt.AlignVCenter
            iconsPadManager: bar.iconsPadManager
            styleTokens: bar.styleTokens
            action: "I.ActionSlide.R"
        }
    }

    // Bloque 3: Status (derecha) — cápsula compacta independiente
    Rectangle {
        id: statusPill
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: statusRow.implicitWidth + Theme.spacingL * 2.2
        height: 54
        radius: height / 2
        color: bar.pillBg
        border.width: 1
        border.color: bar.pillBorder

        RowLayout {
            id: statusRow
            anchors.centerIn: parent
            spacing: Theme.spacingM

            Row {
                Layout.alignment: Qt.AlignVCenter
                spacing: 4

                DCommon.DIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: "sports_esports"
                    size: 16
                    color: bar.gamepadConnected ? bar.fgColor : bar.mutedFg
                }

                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: bar.gamepadBatteryText
                    font.pixelSize: Theme.fontSizeSmall + 1
                    font.weight: Font.Medium
                    color: bar.mutedFg
                }
            }

            Row {
                Layout.alignment: Qt.AlignVCenter
                spacing: 4

                DCommon.DIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: "battery_std"
                    size: 16
                    color: bar.mutedFg
                }

                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: bar.deviceBatteryText
                    font.pixelSize: Theme.fontSizeSmall + 1
                    font.weight: Font.Medium
                    color: bar.mutedFg
                }
            }

            StyledText {
                Layout.alignment: Qt.AlignVCenter
                text: Qt.formatTime(sysClock.date, bar.clockFormat)
                font.pixelSize: Theme.fontSizeLarge
                font.weight: Font.Bold
                color: bar.fgColor
            }

            CircularProgressGlyph {
                Layout.alignment: Qt.AlignVCenter
                ringSize: 36
                centerIcon: bar.profileImage
                centerIconSize: 26
                progressState: bar.startState
                progress: bar.startProgress
                styleTokens: bar.styleTokens
                motionTokens: bar.motionTokens
                iconsPadManager: bar.iconsPadManager
                action: "I.Start"
            }

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: profileLabel.implicitWidth + Theme.spacingL * 1.4
                Layout.preferredHeight: 32
                radius: height / 2
                color: bar.profileBg
                border.width: 1
                border.color: bar.profileBorder

                StyledText {
                    id: profileLabel
                    anchors.centerIn: parent
                    text: bar.resolvedProfile
                    font.pixelSize: Theme.fontSizeSmall + 1
                    font.weight: Font.DemiBold
                    color: bar.profileText
                }
            }
        }
    }
}
