import QtQuick
import QtTest
import "../../core/media/LyricsMatch.js" as LyricsMatch

TestCase {
    id: test
    name: "LyricsMatch"

    function _media(overrides) {
        return Object.assign({
            hasPlayer: true,
            title: "Song",
            artist: "Artist",
            album: "Album",
            length: 200
        }, overrides ?? {})
    }

    function _track(overrides) {
        return Object.assign({
            title: "Song",
            artist: "Artist",
            album: "Album",
            length: 200
        }, overrides ?? {})
    }

    function test_requiresBothTitles() {
        verify(!LyricsMatch.trackMatches(_media({ hasPlayer: false }), _track()))
        verify(!LyricsMatch.trackMatches(_media(), null))
        verify(!LyricsMatch.trackMatches(_media(), _track({ title: "" })))
    }

    function test_sameTitleDifferentArtistIsRejected() {
        verify(!LyricsMatch.trackMatches(_media(), _track({ artist: "Other Artist" })))
    }

    function test_missingLyricsMetadataStaysPermissive() {
        verify(LyricsMatch.trackMatches(_media(), _track({ artist: "", album: "", length: 0 })))
    }

    function test_durationMismatchIsRejected() {
        verify(!LyricsMatch.trackMatches(_media(), _track({ length: 260 })))
    }

    function test_hasValidLyricsUsesTrackMatch() {
        const controller = {
            available: true,
            pending: false,
            state: "ready",
            synced: true,
            lines: [{ x: "line" }],
            plainLines: [],
            track: _track()
        }
        verify(LyricsMatch.hasValidLyrics(_media(), controller))

        controller.track = _track({ artist: "Other Artist" })
        verify(!LyricsMatch.hasValidLyrics(_media(), controller))
    }
}
