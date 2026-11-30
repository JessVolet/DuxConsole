pragma ComponentBehavior: Bound
import QtQuick
import QtTest
import "../../components/widgets"
import "../../core/interaction"

TestCase {
    id: test
    name: "WindowCarousel"
    width: 800
    height: 500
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
        property bool animationsEnabled: true
        property int durationFast: 40
        property int durationNormal: 40
        property int durationMorph: 40
        property int fadeInDuration: 40
        property int fadeOutDuration: 40
        property int easingSnappy: Easing.OutCubic
        property int easingSmooth: Easing.InOutCubic
        property int fadeInEasing: Easing.OutCubic
        property int fadeOutEasing: Easing.InCubic
    }

    QtObject {
        id: wm
        property var windows: []
    }

    WindowCarousel {
        id: carousel
        width: 700
        height: 300
        iconOnly: true
        windowManager: wm
        layerManager: layers
        navigationManager: nav
        styleTokens: style
        motionTokens: motion
    }

    function entry(id) {
        return {
            id: id,
            title: "Window " + id,
            appId: "app",
            appName: "App",
            workspaceIndex: 0,
            output: "DP-1",
            isFocused: false,
            isFullscreen: false
        }
    }

    function test_externalSelectionSyncsIndex() {
        wm.windows = [entry("10"), entry("20"), entry("30")]
        carousel.selectedWindowId = "30"
        compare(carousel.selectedWindow.id, "30")
        compare(carousel.focusZone.currentSubIndex, 2)
    }

    function test_cycleContinuesFromExternalSelection() {
        wm.windows = [entry("10"), entry("20"), entry("30")]
        carousel.selectedWindowId = "30"
        compare(carousel.cycle(1), true)
        compare(carousel.selectedWindowId, "10")
        compare(carousel.focusZone.currentSubIndex, 0)
    }
}
