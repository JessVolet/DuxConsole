pragma ComponentBehavior: Bound
import QtQuick
import QtTest
import "../../components/widgets"
import "../../core/interaction"
import "../../services"

TestCase {
    id: test
    name: "AchievementService"
    width: 900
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

    Item {
        id: mockBridge
        property bool connected: true
        property var sent: []
        property bool sessionActive: false
        property int sessionGameId: 0

        function sendCommand(action, params, callback) {
            sent.push({ action: action, params: params })
            if (!callback)
                return "req-1"
            if (action === "session.current") {
                callback(true, {
                    active: sessionActive,
                    session: sessionActive ? { ra_game_id: sessionGameId, game_title: "Yoshi's Island" } : null
                }, "")
            } else if (action === "ra.games") {
                callback(true, {
                    Count: 2,
                    Total: 2,
                    Results: [
                        { GameID: 1479, Title: "Kirby's Adventure", ConsoleName: "NES/Famicom", MaxPossible: 60, NumAwardedHardcore: 29, ImageIcon: "https://example.com/1479.png" },
                        { GameID: 558, Title: "Yoshi's Island", ConsoleName: "SNES", MaxPossible: 63, NumAwardedHardcore: 12, ImageIcon: "https://example.com/558.png" }
                    ]
                }, "")
            } else if (action === "ra.game_achievements") {
                const gid = params?.game_id ?? 0
                callback(true, {
                    ID: gid,
                    Title: gid === 1479 ? "Kirby's Adventure" : "Yoshi's Island",
                    ConsoleName: gid === 1479 ? "NES/Famicom" : "SNES",
                    image_box_art_local: "/tmp/box_" + gid + ".png",
                    NumAchievements: 2,
                    NumAwardedToUserHardcore: 1,
                    Achievements: [
                        {
                            ID: gid * 10 + 1,
                            Title: "First",
                            Description: "Earned badge",
                            Points: 5,
                            BadgeName: "100",
                            badge_unlocked_path: "/tmp/100.png",
                            badge_locked_path: "/tmp/100_lock.png",
                            DateEarned: "2025-04-13 04:32:51",
                            DateEarnedHardcore: "2025-04-13 04:32:51",
                            DisplayOrder: 1
                        },
                        {
                            ID: gid * 10 + 2,
                            Title: "Second",
                            Description: "Locked badge",
                            Points: 10,
                            BadgeName: "101",
                            badge_unlocked_path: "/tmp/101.png",
                            badge_locked_path: "/tmp/101_lock.png",
                            DateEarned: "",
                            DateEarnedHardcore: "",
                            DisplayOrder: 2
                        }
                    ]
                }, "")
            }
            return "req-1"
        }
    }

    Component {
        id: serviceComp
        AchievementService {
            bridge: mockBridge
            live: true
        }
    }

    Component {
        id: gridComp
        AchievementBadgeGrid {
            width: 640
            height: 300
            layerManager: layers
            navigationManager: nav
            styleTokens: style
            motionTokens: motion
        }
    }

    function test_loads_and_caches_game_and_badges() {
        mockBridge.sent = []
        const service = createTemporaryObject(serviceComp, test)
        verify(service !== null)

        compare(service.games.length, 2)
        compare(service.selectedGameId, 1479)
        compare(service.selectedGame.cover, "file:///tmp/box_1479.png")
        compare(service.achievements.length, 2)
        compare(service.achievements[0].unlocked, true)
        compare(service.achievements[0].icon, "file:///tmp/100.png")
        compare(service.achievements[1].unlocked, false)
        compare(service.achievements[1].icon, "file:///tmp/101_lock.png")

        // Switch to second game, then back to first; first should hit cache
        service.selectGame(558, false)
        compare(service.selectedGameId, 558)
        compare(service.selectedGame.cover, "file:///tmp/box_558.png")

        const callsBefore = mockBridge.sent.length
        service.selectGame(1479, false)
        compare(service.selectedGameId, 1479)
        compare(mockBridge.sent.length, callsBefore)

        // Pin and unpin achievement
        service.togglePinAchievement(service.achievements[1], service.selectedGame)
        verify(service.isPinned(service.achievements[1]))
        compare(service.pinnedAchievement.title, "Second")
        service.togglePinAchievement(service.achievements[1], service.selectedGame)
        compare(service.pinnedAchievement, null)
    }

    function test_active_session_selects_running_game() {
        mockBridge.sessionActive = true
        mockBridge.sessionGameId = 558
        const service = createTemporaryObject(serviceComp, test)
        verify(service !== null)

        compare(service.activeSessionGameId, 558)
        compare(service.selectedGameId, 558)
        mockBridge.sessionActive = false
        mockBridge.sessionGameId = 0
    }

    function test_badge_grid_selection_syncs() {
        const service = createTemporaryObject(serviceComp, test)
        verify(service !== null)

        const grid = createTemporaryObject(gridComp, test, { model: service.achievements })
        verify(grid !== null)

        compare(grid.selectedKey, service.achievements[0].key)
        grid.selectedKey = service.achievements[1].key
        compare(grid.selectedTarget.title, "Second")
        compare(grid.focusZone.currentSubIndex, 1)
    }
}
