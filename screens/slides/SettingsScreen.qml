import QtQuick
import "../../core/shell"
import "../../components/primitives/text"

ScreenBase {
    id: root
    screenId: "settings"
    title: root.tr("nav.settings", "Settings")

    DisplayTitle {
        anchors.centerIn: parent
        text: root.title
        styleTokens: root.styleTokens
    }
}
