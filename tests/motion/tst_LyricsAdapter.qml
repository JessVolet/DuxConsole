import QtQuick
import QtTest
import qs.Services
import "../../services"

TestCase {
    id: test
    name: "LyricsAdapter"

    QtObject {
        id: media
        property bool hasPlayer: true
        property string title: "Song"
        property string artist: "Artist"
        property string album: "Album"
        property real length: 200
    }

    LyricsAdapter {
        id: adapter
        mediaService: media
        active: true
    }

    function init() {
        LyricsService.controller.track = ({ title: "Song", artist: "Artist", album: "Album", length: 200 })
        LyricsService.controller.available = true
        LyricsService.controller.pending = false
        LyricsService.controller.state = "ready"
        LyricsService.controller.synced = true
        LyricsService.controller.lines = [{ x: "Line" }]
        LyricsService.controller.plainLines = []
        LyricsService.controller.activeIndex = 0
    }

    function cleanup() {
        LyricsService.controller.track = null
        LyricsService.controller.available = false
        LyricsService.controller.pending = false
        LyricsService.controller.state = "none"
        LyricsService.controller.synced = false
        LyricsService.controller.lines = []
        LyricsService.controller.plainLines = []
        LyricsService.controller.activeIndex = -1
    }

    function test_currentLineComesFromMatchingTrack() {
        compare(adapter.hasLyrics, true)
        compare(adapter.currentLine, "Line")
    }

    function test_mismatchedTrackHasNoLyrics() {
        LyricsService.controller.track = ({ title: "Other Song" })
        compare(adapter.hasLyrics, false)
        compare(adapter.currentLine, "")
    }
}
