import QtQuick
import qs.Services
import "../core/media/LyricsMatch.js" as LyricsMatch

Item {
    id: adapter
    visible: false

    property var mediaService: null
    property bool active: false

    LyricsSubscription {
        active: adapter.active && Boolean(adapter.mediaService?.hasPlayer)
    }

    readonly property var controller: LyricsService.controller
    readonly property bool hasValidLyrics: LyricsMatch.hasValidLyrics(mediaService, controller)
    readonly property bool synced: Boolean(controller?.synced)
    readonly property var lines: controller?.lines ?? []
    readonly property var plainLines: controller?.plainLines ?? []
    readonly property int activeIndex: controller?.activeIndex ?? -1
    readonly property bool hasSynced: Boolean(hasValidLyrics && synced && lines.length > 0)
    readonly property bool hasPlain: Boolean(hasValidLyrics && !synced && plainLines.length > 0)
    readonly property bool hasLyrics: hasSynced || hasPlain

    readonly property string currentLine: {
        if (!hasLyrics)
            return ""
        if (synced) {
            if (activeIndex < 0 || activeIndex >= lines.length)
                return ""
            return String(lines[activeIndex]?.x ?? "").trim()
        }
        return String(plainLines?.[0] ?? "").trim()
    }
}
