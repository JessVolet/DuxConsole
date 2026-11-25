import QtQuick
import QtTest
import "../../core/shell"

TestCase {
    id: test
    name: "IconsPadManager"

    IconsPadManager { id: pad }

    function test_uiAssetResolvesFromConfig() {
        pad.iconsConfig = ({ ui: { audio_output: "assets/icons/media/lyrics.svg" } })
        verify(pad.resolveUiIcon("audio_output").toString().indexOf("lyrics.svg") !== -1)
    }

    function test_unknownUiIconIsEmpty() {
        compare(pad.resolveUiIcon("missing"), "")
    }
}
