import QtQuick
import "../../core/shell"
import "../../components/primitives/text"

ScreenBase {
    id: root
    screenId: "achievements"
    title: root.tr("nav.achievements", "Achievements")

    DisplayTitle {
        anchors.centerIn: parent
        text: root.title
        styleTokens: root.styleTokens
    }
}
