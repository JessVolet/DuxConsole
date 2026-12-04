pragma ComponentBehavior: Bound

import QtQuick

Item {
    id: manager
    clip: true

    required property var registry
    required property var inputManager
    property var layerManager: null
    property var navigationManager: null
    property var iconsPadManager: null
    property var i18n: null
    property var styleTokens: null
    property var motionTokens: null
    property var windowManager: null
    property var windowIconProvider: null
    property var controllerService: null
    property var mediaService: null
    property var audioService: null
    property var lyricsAdapter: null
    property var captureService: null
    property var achievementService: null
    property var settingsService: null
    property var libraryService: null
    property bool overlayActive: false
    property int currentIndex: 0

    readonly property real slideOffsetRatio: 0.06
    property int _slideDirection: 1
    property int _slideTargetIndex: -1
    property int _entranceToken: 0

    signal closeOverlayRequested()

    readonly property var currentScreenMeta: registry.screens[currentIndex] ?? null
    readonly property var visibleScreens: registry.visibleScreens ?? registry.screens
    readonly property int currentVisibleIndex: visibleScreens.findIndex(entry => entry.id === currentScreenMeta?.id)
    readonly property var currentLoader: screenRepeater.count > currentIndex
        ? screenRepeater.itemAt(currentIndex)
        : null
    readonly property var activeScreen: currentLoader ? currentLoader.item : null
    readonly property string loadError: currentLoader ? currentLoader.loadError : ""
    readonly property string failedSource: currentLoader ? currentLoader.failedSource : ""

    onCurrentIndexChanged: _ensureFocus()

    onOverlayActiveChanged: {
        if (overlayActive) {
            Qt.callLater(_startEntrance)
            return
        }
        _slideTargetIndex = -1
        if (currentScreenMeta?.hidden)
            select(visibleScreens[0]?.id ?? "")
    }

    function _startEntrance() {
        if (!overlayActive)
            return
        _slideDirection = 1
        _slideTargetIndex = -1
        _entranceToken += 1
    }

    function _ensureFocus() {
        // The previous screen stays loaded (hidden), so move focus off its
        // zones explicitly instead of relying on their destruction.
        if (overlayActive && navigationManager)
            navigationManager.ensureFocus(layerManager?.topLayer)
    }

    function select(slideId) {
        const index = registry.screens.findIndex(entry =>
            entry.id === slideId || (entry.aliases ?? []).includes(slideId))
        if (index < 0)
            return false
        _selectIndex(index)
        return true
    }

    function _selectIndex(index) {
        if (index === currentIndex)
            return
        const target = visibleScreens.findIndex(entry => entry.id === registry.screens[index].id)
        if (currentVisibleIndex >= 0 && target >= 0)
            _beginSlide(target > currentVisibleIndex ? 1 : -1, index)
        else
            _beginSlide(index > currentIndex ? 1 : -1, index)
        currentIndex = index
    }

    function _beginSlide(direction, index) {
        if (!overlayActive)
            return
        _slideDirection = direction
        _slideTargetIndex = index
    }

    function _step(delta) {
        const screens = registry.screens
        if (!screens.length)
            return
        let index = currentIndex
        for (let i = 0; i < screens.length; ++i) {
            index = (index + delta + screens.length) % screens.length
            if (!screens[index].hidden) {
                _beginSlide(delta, index)
                currentIndex = index
                return
            }
        }
    }

    function next() {
        _step(1)
    }

    function prev() {
        _step(-1)
    }

    function _inject(loader, index) {
        const item = loader.item
        if (!item) return
        if ("inputManager" in item)
            item.inputManager = manager.inputManager
        if ("layerManager" in item)
            item.layerManager = manager.layerManager
        if ("navigationManager" in item)
            item.navigationManager = manager.navigationManager
        if ("iconsPadManager" in item)
            item.iconsPadManager = manager.iconsPadManager
        if ("i18n" in item)
            item.i18n = manager.i18n
        if ("styleTokens" in item)
            item.styleTokens = manager.styleTokens
        if ("motionTokens" in item)
            item.motionTokens = manager.motionTokens
        if ("windowManager" in item)
            item.windowManager = manager.windowManager
        if ("windowIconProvider" in item)
            item.windowIconProvider = manager.windowIconProvider
        if ("controllerService" in item)
            item.controllerService = manager.controllerService
        if ("mediaService" in item)
            item.mediaService = manager.mediaService
        if ("audioService" in item)
            item.audioService = manager.audioService
        if ("lyricsAdapter" in item)
            item.lyricsAdapter = manager.lyricsAdapter
        if ("captureService" in item)
            item.captureService = manager.captureService
        if ("achievementService" in item)
            item.achievementService = manager.achievementService
        if ("settingsService" in item)
            item.settingsService = manager.settingsService
        if ("libraryService" in item)
            item.libraryService = manager.libraryService
        if ("registry" in item)
            item.registry = manager.registry
        if ("currentSlideIndex" in item)
            item.currentSlideIndex = index
    }

    // One loader per screen stays loaded while the overlay is open, so a slide
    // switch only changes visibility instead of rebuilding the whole scene.
    // Closing keeps the current screen loaded but paused, so reopening it is
    // cheap; every other screen unloads to keep the shell idle.
    Repeater {
        id: screenRepeater
        model: manager.registry.screens
        delegate: Loader {
            id: slideLoader
            required property int index
            required property var modelData

            property bool keep: false
            property string loadError: ""
            property string failedSource: ""
            property real slideX: 0
            property int entranceToken: manager._entranceToken

            function _startSlide(direction, durationMs) {
                slideAnimation.stop()
                slideAnimation.duration = durationMs !== undefined
                    ? durationMs
                    : (manager.motionTokens ? manager.motionTokens.durationMorph : 280)
                slideX = direction * manager.width * manager.slideOffsetRatio
                slideAnimation.from = slideX
                slideAnimation.to = 0
                slideAnimation.start()
            }

            anchors.fill: parent
            active: manager.overlayActive ? (index === manager.currentIndex || keep) : (index === manager.currentIndex)
            visible: manager.overlayActive && index === manager.currentIndex
            source: active ? Qt.resolvedUrl(modelData.source) : ""
            transform: Translate { x: slideLoader.slideX }

            onVisibleChanged: {
                if (!visible) {
                    slideAnimation.stop()
                    slideX = 0
                    return
                }
                keep = true
                if (index === manager._slideTargetIndex) {
                    manager._slideTargetIndex = -1
                    _startSlide(manager._slideDirection)
                }
                manager._ensureFocus()
            }

            onEntranceTokenChanged: {
                if (index === manager.currentIndex)
                    _startSlide(manager._slideDirection, manager.motionTokens ? manager.motionTokens.sheetEntranceDuration : 300)
            }

            NumberAnimation {
                id: slideAnimation
                target: slideLoader
                property: "slideX"
                duration: manager.motionTokens ? manager.motionTokens.durationMorph : 280
                easing.type: manager.motionTokens ? manager.motionTokens.easingSnappy : Easing.OutCubic
            }

            onActiveChanged: {
                if (active)
                    return
                keep = false
                loadError = ""
                failedSource = ""
            }

            onStatusChanged: {
                if (status === Loader.Ready) {
                    loadError = ""
                    failedSource = ""
                } else if (status === Loader.Error) {
                    failedSource = source.toString()
                    const probe = Qt.createComponent(source)
                    loadError = probe.status === Component.Error
                        ? probe.errorString()
                        : "Error al cargar la pantalla (Loader.Error)"
                    probe.destroy()
                }
            }

            onLoaded: manager._inject(slideLoader, index)

            Connections {
                target: slideLoader.item ?? null
                function onCloseOverlayRequested() {
                    manager.closeOverlayRequested()
                }
            }

            // Screens use this to pause reactive work while cached but hidden.
            Binding {
                target: slideLoader.item
                property: "screenActive"
                value: manager.overlayActive && slideLoader.index === manager.currentIndex
                when: slideLoader.item !== null && ("screenActive" in slideLoader.item)
            }
        }
    }
}
