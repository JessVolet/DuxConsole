import QtQuick
import "../../core/shell"
import "../../components/primitives/text"

ScreenBase {
    id: root
    screenId: "captures"
    title: root.tr("nav.captures", "Captures")

    DisplayTitle {
        anchors.centerIn: parent
        text: root.title
        styleTokens: root.styleTokens
    }
}
