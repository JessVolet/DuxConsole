import QtQuick
import qs.Common
import qs.DCommon.Widgets as DCommon

// Small transport control used by the Sound mini player.
Item {
    id: button

    property string iconName: ""
    property bool primary: false
    property var styleTokens: null

    signal clicked()

    implicitWidth: 32
    implicitHeight: 32
    opacity: enabled ? 1 : 0.4
    Accessible.role: Accessible.Button
    Accessible.name: iconName
    Accessible.ignored: !enabled

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: button.primary
            ? (button.styleTokens ? button.styleTokens.m3Primary : Theme.primary)
            : (button.styleTokens ? button.styleTokens.m3SurfaceContainer : Theme.surfaceContainer)

        DCommon.DIcon {
            anchors.centerIn: parent
            visible: button.iconName !== ""
            name: button.iconName
            size: 18
            color: button.primary
                ? (button.styleTokens ? button.styleTokens.m3OnPrimary : Theme.onPrimary)
                : (button.styleTokens ? button.styleTokens.m3OnSurface : Theme.onSurface)
        }
    }

    TapHandler {
        enabled: button.enabled
        onTapped: button.clicked()
    }
}
