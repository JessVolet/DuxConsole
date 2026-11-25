import QtQuick
import QtTest
import "../../services"

TestCase {
    id: test
    name: "AudioControlService"

    QtObject {
        id: appAudio
        property real volume: 0.5
        property bool muted: false
    }

    QtObject {
        id: appNode
        property bool isStream: true
        property bool isSink: true
        property var audio: appAudio
        property string name: "app"
        property var properties: ({ "application.id": "app", "media.name": "Track" })
    }

    QtObject {
        id: backend
        property var allNodes: []
        property var sink: null
        property var source: null

        function addRef() {}
        function removeRef() {}
        function displayName(node) { return "App" }
        function getMaxVolumePercent(node) { return 100 }
    }

    AudioControlService {
        id: service
        backend: backend
        live: false
    }

    function test_inactiveDoesNotBuildSnapshots() {
        backend.allNodes = [appNode]

        compare(service.applications.length, 0)

        service.live = true
        tryVerify(() => service.applications.length === 1)
    }
}
