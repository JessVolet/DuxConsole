import QtQuick

QtObject {
    property string path: ""
    property bool blockLoading: false
    property bool watchChanges: false

    signal loaded()
    signal fileChanged()

    function reload() {}
    function text() { return "{}" }
}
