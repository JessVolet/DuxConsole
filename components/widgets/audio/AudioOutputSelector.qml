import QtQuick

AudioDeviceSelector {
    property var audioService: null
    model: audioService?.outputs ?? []
    zoneId: "audio-outputs"
    iconKind: "output"
    sectionTitle: tr("audio.outputs", "Output devices")
}
