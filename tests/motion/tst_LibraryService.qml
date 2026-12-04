pragma ComponentBehavior: Bound
import QtQuick
import QtTest
import "../../core/interaction"
import "../../core/motion"
import "../../core/shell"
import "../../screens/library"
import "../../services"

TestCase {
    id: test
    name: "LibraryService"
    width: 900
    height: 600
    visible: true
    when: windowShown

    LayerManager { id: layers; navigationManager: nav }
    NavigationManager { id: nav; layerManager: layers; rootContainer: test }
    StyleTokens { id: style }
    MotionTokens { id: motion; animationsEnabled: false }

    QtObject {
        id: mockBridge
        property bool connected: true
        property var sent: []
        property bool failFavorite: false
        property var nextGames: [
            {
                id: 10,
                title: "Hollow Knight",
                source: "steam",
                platform: "pc",
                cover_path: "/tmp/hk_cover.jpg",
                hero_path: "/tmp/hk_hero.jpg",
                is_installed: true,
                is_favorite: false,
                playtime_sec: 3600
            },
            {
                id: 20,
                title: "Celeste",
                source: "steam",
                platform: "pc",
                cover_path: "/tmp/cel_cover.jpg",
                hero_path: "/tmp/cel_hero.jpg",
                is_installed: true,
                is_favorite: true,
                playtime_sec: 1800
            }
        ]
        signal event(string topic, var data)

        function sendCommand(action, params, callback) {
            sent.push({ action: action, params: params })
            if (action === "library.list" && callback) {
                callback(true, { games: nextGames }, "")
            } else if (action === "session.active" && callback) {
                callback(true, { game_id: 0 }, "")
            } else if (action === "library.detail" && callback) {
                callback(true, { id: params.game_id, title: "Hollow Knight", ra_progress: { earned: 12, total: 63 } }, "")
            } else if (action === "library.favorite" && callback) {
                if (failFavorite)
                    callback(false, null, "favorite_error")
                else
                    callback(true, { ok: true }, "")
            } else if (action === "library.launch" && callback) {
                callback(true, { ok: true }, "")
            } else if (action === "library.sync" && callback) {
                callback(true, { synced: 2 }, "")
            } else if (callback) {
                callback(true, {}, "")
            }
        }
    }

    Component {
        id: serviceComp
        LibraryService {
            bridge: mockBridge
            live: true
        }
    }

    Component {
        id: detailHostComp
        Item {
            width: 800
            height: 600
            property alias originZone: az
            property alias modal: dm
            property string pickedProfile: ""
            property int launchedGame: 0
            property string launchedProfile: ""

            FocusZone {
                id: az
                zoneId: "lib-actions"
                layerManager: layers
                navigationManager: nav
                defaultFocus: true
                width: 120
                height: 120
                x: 500
                y: 60
            }

            GameDetailModal {
                id: dm
                sourceItem: az
                connected: true
                game: ({ gameId: 10, title: "Hollow Knight", source: "steam", platform: "pc", isInstalled: true, playtimeSec: 3600 })
                detail: ({ id: 10, title: "Hollow Knight", playtime_sec: 3600, ra_progress: { earned: 12, total: 63 } })
                profiles: ["xbox360", "ps3"]
                layerManager: layers
                navigationManager: nav
                styleTokens: style
                motionTokens: motion
                onProfileSelected: p => { pickedProfile = p }
                onLaunchRequested: (gid, prof) => { launchedGame = gid; launchedProfile = prof }
            }
        }
    }

    function test_list_diffing_and_filters() {
        mockBridge.sent = []
        const service = createTemporaryObject(serviceComp, test)
        verify(service !== null)

        compare(service.count, 2)
        compare(service.gamesModel.get(0).gameId, 10)
        compare(service.gamesModel.get(0).title, "Hollow Knight")
        compare(service.gamesModel.get(1).gameId, 20)

        // Update playtime in place without changing order
        mockBridge.nextGames = [
            { id: 10, title: "Hollow Knight", source: "steam", platform: "pc", is_installed: true, is_favorite: false, playtime_sec: 7200 },
            { id: 20, title: "Celeste", source: "steam", platform: "pc", is_installed: true, is_favorite: true, playtime_sec: 1800 }
        ]
        service.refresh()
        compare(service.count, 2)
        compare(service.gamesModel.get(0).playtimeSec, 7200)

        // Filter params (default is "installed")
        compare(service.activeFilter, "installed")
        mockBridge.sent = []
        service.setFilter("recent")
        const recentCall = mockBridge.sent.find(c => c.action === "library.list")
        verify(recentCall !== undefined)
        compare(recentCall.params.preset, "recent")

        mockBridge.sent = []
        service.setFilter("favorites")
        const favCall = mockBridge.sent.find(c => c.action === "library.list")
        verify(favCall !== undefined)
        compare(favCall.params.favorites_only, true)
    }

    function test_favorite_launch_and_events() {
        mockBridge.sent = []
        mockBridge.failFavorite = false
        const service = createTemporaryObject(serviceComp, test)
        verify(service !== null)

        let launchedId = 0
        let failedErr = ""
        service.launchSucceeded.connect(gid => { launchedId = gid })
        service.launchFailed.connect(err => { failedErr = err })

        // Favorite toggle + rollback on failure
        service.toggleFavorite(10)
        compare(service.gamesModel.get(0).isFavorite, true)

        mockBridge.failFavorite = true
        service.toggleFavorite(10)
        compare(service.gamesModel.get(0).isFavorite, true) // rolled back
        compare(service.lastError, "favorite_error")

        // Launch with profile
        mockBridge.sent = []
        service.launch(10, "xbox360")
        const launchCall = mockBridge.sent.find(c => c.action === "library.launch")
        verify(launchCall !== undefined)
        compare(launchCall.params.game_id, 10)
        compare(launchCall.params.gamepad_profile_id, "xbox360")
        compare(launchedId, 10)

        // Push events
        mockBridge.event("session.starting", { game_id: 20 })
        compare(service.launching, true)
        compare(service.launchingGameId, 20)

        mockBridge.event("session.started", { game_id: 20 })
        compare(service.launching, false)
        compare(service.activeSessionGameId, 20)
        compare(launchedId, 20)

        mockBridge.event("session.failed", { error: "missing_binary" })
        compare(service.launching, false)
        compare(failedErr, "missing_binary")

        mockBridge.event("session.ended", {})
        compare(service.activeSessionGameId, 0)
    }

    function test_detail_modal_profile_launch_and_focus_restore() {
        layers.reset()
        const host = createTemporaryObject(detailHostComp, test)
        verify(host !== null)

        nav.ensureFocus("dashboard")
        compare(layers.activeZone, host.originZone)

        layers.push("game-detail")
        tryVerify(() => layers.activeZone !== null)
        verify(host.modal.isOpen)
        compare(host.modal.focusedRow, 0)

        // Right cycles profile to xbox360
        nav.handleAction("I.Dpad.Right", null)
        compare(host.pickedProfile, "xbox360")

        // Down moves to Play button, Accept launches with selected profile
        nav.handleAction("I.Dpad.Down", null)
        compare(host.modal.focusedRow, 1)
        nav.handleAction("I.Accept", null)
        compare(host.launchedGame, 10)
        compare(host.launchedProfile, "xbox360")

        // Pop restores exact origin focus
        verify(layers.pop())
        nav.ensureFocus("dashboard")
        compare(layers.activeZone, host.originZone)
    }
}
