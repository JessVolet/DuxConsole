pragma ComponentBehavior: Bound
import QtQuick
import QtTest
import "../../components/widgets/audio"
import "../../core/interaction"

TestCase {
    id: test
    name: "AppVolumeMixer"
    width: 1100
    height: 500
    visible: true
    when: windowShown

    QtObject { id: backend; property var applications: [] }
    LayerManager { id: layers; navigationManager: nav }
    NavigationManager { id: nav; layerManager: layers; rootContainer: test }

    AppVolumeMixer {
        id: mixer
        width: 900
        audioService: backend
        zoneId: "test-app-mixer"
        layerManager: layers
        navigationManager: nav
    }

    function entry(key) {
        return { key: key, kind: "app", title: key, subtitle: "", appId: "", volume: 0.5, maxVolume: 1,
                 muted: false, pinned: false, active: false, hasOptions: false,
                 canSetVolume: true, canMute: true }
    }

    function test_externalKeySyncsIndex() {
        backend.applications = [entry("a"), entry("b"), entry("c")]
        mixer.selectedKey = "c"
        compare(mixer.selectedTarget?.key ?? "", "c")
        compare(mixer.selectedIndex, 2)
        compare(mixer.focusZone.currentSubIndex, 2)
    }

    function test_cyclingKeepsSelectionAuthority() {
        backend.applications = [entry("a"), entry("b")]
        mixer.selectedKey = "a"
        mixer.focusZone.currentSubIndex = 0
        nav.ensureFocus("dashboard")
        mixer.focusZone.cycleSubItem(1)
        compare(mixer.selectedKey, "b")
        compare(mixer.selectedIndex, 1)
        compare(mixer.focusZone.currentSubIndex, 1)
    }

    function test_modelUpdatePreservesOrRepairsSelection() {
        backend.applications = [entry("a"), entry("b"), entry("c")]
        mixer.selectedKey = "b"
        const louder = entry("b")
        louder.volume = 0.9
        backend.applications = [entry("a"), louder, entry("c")]
        compare(mixer.selectedKey, "b")
        backend.applications = [entry("a"), entry("c")]
        compare(mixer.selectedKey, "a")
        compare(mixer.focusZone.currentSubIndex, 0)
    }

    function test_emptyModelClearsSelection() {
        backend.applications = []
        compare(mixer.selectedKey, "")
        verify(mixer.selectedTarget === null)
    }
}
