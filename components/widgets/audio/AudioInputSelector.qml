import QtQuick

AudioDeviceSelector {
    property var audioService: null
    model: audioService?.inputs ?? []
    zoneId: "audio-inputs"
    iconKind: "input"
    sectionTitle: tr("audio.inputs", "Input devices")
}
