import QtQuick

Text {
    id: label

    property alias name: label.text
    property alias size: label.font.pixelSize

    font.pixelSize: 16
}
