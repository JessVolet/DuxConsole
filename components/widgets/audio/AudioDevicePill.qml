import QtQuick
import qs.Common
import qs.Widgets

// Segmented device pill. The filled pill is the active device; the border marks
// the pill selected by LT/RT before pressing A.
Rectangle {
    id: pill

    property string text: ""
    property bool active: false
    property bool focused: false
    property var styleTokens: null

    implicitHeight: 36
    implicitWidth: label.implicitWidth + Theme.spacingL * 2
    radius: height / 2
    color: active
        ? (styleTokens ? styleTokens.m3Primary : Theme.primary)
        : (styleTokens ? styleTokens.m3SurfaceContainer : Theme.surfaceContainer)
    clip: true
    border.width: focused && !active ? 2 : 0
    border.color: styleTokens ? styleTokens.m3Primary : Theme.primary
    Accessible.role: Accessible.RadioButton
    Accessible.name: text
    Accessible.selected: active
    Accessible.focused: focused

    StyledText {
        id: label
        anchors.centerIn: parent
        width: Math.max(0, pill.width - Theme.spacingL * 2)
        horizontalAlignment: Text.AlignHCenter
        text: pill.text
        font.pixelSize: Theme.fontSizeMedium
        font.weight: pill.active ? Font.Bold : Font.Medium
        color: pill.active
            ? (pill.styleTokens ? pill.styleTokens.m3OnPrimary : Theme.onPrimary)
            : (pill.styleTokens ? pill.styleTokens.m3OnSurface : Theme.onSurface)
        elide: Text.ElideRight
        maximumLineCount: 1
    }
}
