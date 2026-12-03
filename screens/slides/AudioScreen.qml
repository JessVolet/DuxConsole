import QtQuick
import "../../core/shell"
import "../../components/widgets/audio"
import "../modals"

ScreenBase {
    id: screen
    screenId: "sound"
    title: tr("nav.sound", "Sound")
    screenActionHints: [
        { action: "I.Action", labelKey: "media.expand", fallback: "Open player" }
    ]

    function handleScreenAction(action, payload) {
        if (action === "I.Action") {
            screen.layerManager?.push("media-player")
            return true
        }
        return false
    }

    AudioControls {
        id: audioControls
        anchors.fill: parent
        audioService: screen.audioService
        mediaService: screen.mediaService
        lyricsAdapter: screen.lyricsAdapter
        inputManager: screen.inputManager
        layerManager: screen.layerManager
        navigationManager: screen.navigationManager
        iconsPadManager: screen.iconsPadManager
        styleTokens: screen.styleTokens
        motionTokens: screen.motionTokens
        i18n: screen.i18n
        screenActive: screen.screenActive
        mediaTransformActive: mediaModal.transformActive
        onMediaExpandRequested: screen.layerManager?.push("media-player")
    }

    MediaPlayerModal {
        id: mediaModal
        ownerActive: screen.screenActive
        sourceItem: audioControls.mediaCard
        mediaService: screen.mediaService
        lyricsAdapter: screen.lyricsAdapter
        layerManager: screen.layerManager
        navigationManager: screen.navigationManager
        iconsPadManager: screen.iconsPadManager
        styleTokens: screen.styleTokens
        motionTokens: screen.motionTokens
        i18n: screen.i18n
    }
}
