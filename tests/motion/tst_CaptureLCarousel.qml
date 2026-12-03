pragma ComponentBehavior: Bound
import QtQuick
import QtTest
import "../../components/widgets"
import "../../core/interaction"
import "../../services"

TestCase {
    id: test
    name: "CaptureLCarousel"
    width: 1524
    height: 740
    visible: true
    when: windowShown

    LayerManager { id: layers; navigationManager: nav }
    NavigationManager { id: nav; layerManager: layers; rootContainer: test }

    QtObject {
        id: style
        property real skewAngle: -8
        property color accentColor: "#fd9c97"
        property color errorColor: "#B00020"
        property color m3Surface: "#130c0c"
        property color m3SurfaceLow: "#191111"
        property color m3SurfaceContainer: "#201717"
        property color m3SurfaceHigh: "#271d1d"
        property color m3SurfaceHighest: "#2e2323"
        property color m3OnSurface: "#f7e7e6"
        property color m3OnSurfaceVariant: "#b6a8a7"
        property color m3OutlineVariant: "#504645"
        property color m3Primary: "#fd9c97"
        property color m3OnPrimary: "#5f1f1e"
        property color m3SecondaryContainer: "#6b3836"
        property color m3OnSecondaryContainer: "#ffc1bd"
        function m3Alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }
        function surfaceColor(role) { return "#201717" }
        function disabledSurfaceColor(role) { return "#191111" }
        function onSurfaceColor(role) { return "#f7e7e6" }
        function disabledOnSurfaceColor(role) { return "#b6a8a7" }
        function borderColor(role) { return "#504645" }
    }

    QtObject {
        id: motion
        property bool animationsEnabled: false
        property int durationFast: 0
        property int durationNormal: 0
        property int durationMorph: 0
        property int fadeInDuration: 0
        property int fadeOutDuration: 0
        property int easingSnappy: Easing.Linear
        property int easingSmooth: Easing.Linear
        property int fadeInEasing: Easing.Linear
        property int fadeOutEasing: Easing.Linear
    }

    function makeModel(count) {
        const items = []
        for (let i = 0; i < count; i++) {
            items.push({
                key: "cap-" + i,
                id: i + 1,
                kind: i % 3 === 0 ? "screenshot" : (i % 3 === 1 ? "recording" : "replay"),
                title: "Capture " + i,
                game: "Hollow Knight",
                when: "20:00",
                album: "Juegos",
                favorite: i === 0,
                artwork: "",
                duration: ""
            })
        }
        return items
    }

    Component {
        id: carouselComp
        CaptureLCarousel {
            width: 1524
            height: 740
            styleTokens: style
            motionTokens: motion
        }
    }

    Item {
        id: mockBridge
        property bool connected: true
        property var sent: []
        signal event(string topic, var data)

        function sendCommand(action, params, callback) {
            sent.push({ action: action, params: params })
            if (!callback)
                return "req-1"
            if (action === "vault.list") {
                callback(true, [
                    { id: 10, game_id: 144, kind: "clip", path: "/tmp/clip.mp4", thumb_path: "/tmp/clip.jpg", game_title_snapshot: "Celeste", album: "Juegos", is_favorite: true, duration_ms: 95000, created_at: 1700000000 },
                    { id: 11, kind: "screenshot", path: "/tmp/shot.png", thumb_path: "/tmp/shot_thumb.jpg", game_title_snapshot: "", album: "", is_favorite: false, created_at: 1700000000 }
                ], "")
            } else if (action === "vault.albums") {
                callback(true, [{ album: "Juegos", count: 1 }], "")
            } else if (action === "capture.status") {
                callback(true, { recording: true, replay_active: true, backend: "gpu-screen-recorder" }, "")
            } else if (action === "library.detail") {
                callback(true, { game: { id: 144, cover_path: "/tmp/celeste_cover.png" } }, "")
            } else {
                callback(true, {}, "")
            }
            return "req-1"
        }
    }

    Component {
        id: serviceComp
        CaptureService {
            bridge: mockBridge
            live: true
        }
    }

    function test_fixed_cursor_and_wider_selected_tile() {
        const carousel = createTemporaryObject(carouselComp, test, { model: makeModel(20) })
        verify(carousel !== null)

        compare(carousel.selectedKey, "cap-0")
        compare(carousel.cursorSlot, 1)
        compare(carousel.slotFor(0), 1)
        compare(carousel.slotFor(19), 0)
        compare(carousel.slotFor(1), 2)
        compare(carousel.slotFor(9), 10)
        compare(carousel.slotFor(10), -1)

        // Cycling via step() keeps the selected item at cursorSlot while shifting neighbors
        carousel.step(-1)
        compare(carousel.selectedKey, "cap-19")
        compare(carousel.slotFor(19), 1)
        compare(carousel.slotFor(18), 0)
        compare(carousel.slotFor(0), 2)

        carousel.step(1)
        compare(carousel.selectedKey, "cap-0")

        carousel.selectedKey = "cap-5"
        compare(carousel.slotFor(5), 1)
        compare(carousel.slotFor(4), 0)
        compare(carousel.slotFor(6), 2)

        // Selected tile is wider than regular tiles and bottom row fits within width
        const leftGeo = carousel.slotGeometry(0)
        const selectedGeo = carousel.slotGeometry(carousel.cursorSlot)
        const lastBottomGeo = carousel.slotGeometry(carousel.bottomSlots - 1)
        const sideGeo = carousel.slotGeometry(carousel.bottomSlots)
        verify(selectedGeo.w > leftGeo.w)
        verify(lastBottomGeo.x + lastBottomGeo.w <= carousel.width + 0.5)
        verify(Math.abs(sideGeo.w - sideGeo.h) < 0.5)
    }

    function test_short_viewport_clamps_side_column() {
        const carousel = createTemporaryObject(carouselComp, test, {
            width: 1280,
            height: 540,
            model: makeModel(15)
        })
        verify(carousel !== null)

        const topSideGeo = carousel.slotGeometry(carousel.totalSlots - 1)
        verify(topSideGeo.y >= 0)
    }

    function test_capture_service_normalizes_and_dispatches() {
        mockBridge.sent = []
        const service = createTemporaryObject(serviceComp, test)
        verify(service !== null)

        compare(service.entries.length, 2)
        compare(service.entries[0].key, "10")
        compare(service.entries[0].kind, "recording")
        compare(service.entries[0].artwork, "file:///tmp/clip.jpg")
        compare(service.entries[0].previewArtwork, "file:///tmp/clip.jpg")
        compare(service.entries[0].isVideo, true)
        compare(service.entries[0].mediaUrl, "file:///tmp/clip.mp4")
        compare(service.entries[0].duration, "1:35")
        compare(service.entries[1].title, "shot")
        compare(service.entries[1].isVideo, false)
        compare(service.entries[1].mediaUrl, "")
        compare(service.entries[1].artwork, "file:///tmp/shot_thumb.jpg")
        compare(service.entries[1].previewArtwork, "file:///tmp/shot.png")
        compare(service.albums.length, 1)
        compare(service.recording, true)
        compare(service.replayActive, true)

        service.setFavorite(10, false)
        const favCall = mockBridge.sent.find(c => c.action === "vault.set_favorite")
        verify(favCall !== undefined)
        compare(favCall.params.capture_id, 10)
        compare(favCall.params.favorite, false)

        service.fetchGameArtwork(144)
        const detailCall = mockBridge.sent.find(c => c.action === "library.detail")
        verify(detailCall !== undefined)
        compare(detailCall.params.game_id, 144)
        compare(service.gameArtwork(144), "file:///tmp/celeste_cover.png")

        service.deleteCapture(10)
        const delCall = mockBridge.sent.find(c => c.action === "vault.delete")
        verify(delCall !== undefined)
        compare(delCall.params.capture_id, 10)
    }
}
