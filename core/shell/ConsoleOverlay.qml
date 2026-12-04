import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Common as DmsCommon
import qs.Services as DmsServices
import "../../components/chrome"
import "../../services"
import "../interaction"
import "../motion"

// qmllint disable uncreatable-type
PanelWindow {
    id: overlay

    property bool active: false
    property string requestedScreen: ""
    property int requestedScreenRequest: 0
    property var pluginService: null
    property int _appliedScreenRequest: -1
    property var _openScreen: null
    readonly property var focusedScreen: DmsServices.CompositorService.getFocusedScreen() ?? Quickshell.screens[0] ?? null
    screen: active ? (_openScreen ?? focusedScreen) : focusedScreen
    signal closeRequested()

    // Keep the Wayland surface mapped while closed so reopening does not pay
    // for surface creation. Content stays hidden and input passes through.
    visible: true
    mask: active ? null : emptyRegion
    Region { id: emptyRegion }

    function _applyRequestedScreen() {
        if (!active || requestedScreen === "" || requestedScreenRequest === _appliedScreenRequest)
            return
        _appliedScreenRequest = requestedScreenRequest
        if (!slideManager.select(requestedScreen))
            console.warn("DuxConsole [ConsoleOverlay]: unknown screen", requestedScreen)
    }

    onRequestedScreenRequestChanged: _applyRequestedScreen()

    onActiveChanged: {
        if (active) {
            _openScreen = focusedScreen
            _applyRequestedScreen()
            navigationManager.ensureFocus(layerManager.topLayer)
        } else {
            _openScreen = null
            inputManager.resetState()
            layerManager.reset()
        }
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "dms:plugins:dux-console"
    WlrLayershell.keyboardFocus: active ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    color: "transparent"

    ScreenRegistry { id: screenRegistry }
    LayerManager {
        id: layerManager
        navigationManager: navigationManager
    }
    NavigationManager {
        id: navigationManager
        layerManager: layerManager
        rootContainer: overlayContent
        screenHints: slideManager.activeScreen?.screenActionHints ?? []
    }
    I18n { id: i18n }
    StyleTokens { id: styleTokens }
    MotionTokens { id: motionTokens }

    IconsPadManager {
        id: iconsPadManager
        inputManager: inputManager
        styleTokens: styleTokens
    }

    DconsoleBridge {
        id: dconsoleBridge
        inputManager: inputManager
        overlayActive: overlay.active
    }

    ControllerService {
        id: controllerService
        bridge: dconsoleBridge
    }

    WindowManager {
        id: windowManager
        bridge: dconsoleBridge
    }

    WindowIconProvider {
        id: windowIconProvider
    }

    MediaService {
        id: mediaService
    }
    LyricsAdapter {
        id: lyricsAdapter
        mediaService: mediaService
        active: overlay.active
            && (slideManager.currentScreenMeta?.id === "home" || slideManager.currentScreenMeta?.id === "test2")
    }
    AudioControlService {
        id: audioService
        backend: DmsServices.AudioService
        stateStore: overlay.pluginService
        live: overlay.active && slideManager.currentScreenMeta?.id === "test2"
    }

    CaptureService {
        id: captureService
        bridge: dconsoleBridge
        live: overlay.active && slideManager.currentScreenMeta?.id === "captures"
    }

    AchievementService {
        id: achievementService
        bridge: dconsoleBridge
        stateStore: overlay.pluginService
        live: overlay.active && slideManager.currentScreenMeta?.id === "achievements"
    }

    SettingsService {
        id: settingsService
        bridge: dconsoleBridge
        controllerService: controllerService
        captureService: captureService
        live: overlay.active && slideManager.currentScreenMeta?.id === "settings"
    }

    LibraryService {
        id: libraryService
        bridge: dconsoleBridge
        live: overlay.active && slideManager.currentScreenMeta?.id === "library"
        onLaunchSucceeded: overlay.closeRequested()
    }

    InputManager {
        id: inputManager
        controllerService: controllerService
        onTriggered: (action, payload) => {
            if (!overlay.active)
                return
            if (action === "I.Guide" || action === "I.Guide.Hold") {
                overlay.closeRequested()
                return
            }
            if (action === "I.Refuse") {
                if (!layerManager.pop())
                    overlay.closeRequested()
            } else if ((action === "I.ActionSlide.R" || action === "I.ActionSlide.L") && layerManager.topLayer === "dashboard") {
                if (action === "I.ActionSlide.R")
                    slideManager.next()
                else
                    slideManager.prev()
            } else if (layerManager.topLayer === "dashboard" && slideManager.activeScreen?.handleScreenAction?.(action, payload)) {
                return
            } else {
                navigationManager.handleAction(action, payload)
            }
        }
    }

    Item {
        id: overlayContent
        anchors.fill: parent
        visible: overlay.active
        focus: overlay.active

        Keys.onPressed: event => inputManager.processKeyEvent(event, true)
        Keys.onReleased: event => inputManager.processKeyEvent(event, false)

        Bg {
            styleTokens: styleTokens
        }

        Item {
            id: uiLayer
            anchors.fill: parent

            // Chrome persistente del dashboard (no se destruye al cambiar de slide)
            TopBar {
                id: topBar
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: DmsCommon.Theme.spacingXL
                styleTokens: styleTokens
                motionTokens: motionTokens
                i18n: i18n
                iconsPadManager: iconsPadManager
                screens: screenRegistry.visibleScreens
                currentIndex: slideManager.currentVisibleIndex
                tabControlsEnabled: layerManager.topLayer === "dashboard"
                gamepadConnected: controllerService.padConnected
                gamepadBattery: controllerService.hasBattery ? controllerService.batteryCapacity / 100 : -1
                onSlideRequested: slideId => {
                    if (layerManager.topLayer === "dashboard")
                        slideManager.select(slideId)
                }
            }

            SlideManager {
                id: slideManager
                anchors.top: topBar.bottom
                anchors.topMargin: DmsCommon.Theme.spacingM
                anchors.bottom: footerBar.top
                anchors.bottomMargin: DmsCommon.Theme.spacingM
                anchors.left: parent.left
                anchors.right: parent.right
                registry: screenRegistry
                inputManager: inputManager
                overlayActive: overlay.active
                layerManager: layerManager
                navigationManager: navigationManager
                iconsPadManager: iconsPadManager
                i18n: i18n
                styleTokens: styleTokens
                motionTokens: motionTokens
                windowManager: windowManager
                windowIconProvider: windowIconProvider
                controllerService: controllerService
                mediaService: mediaService
                audioService: audioService
                lyricsAdapter: lyricsAdapter
                captureService: captureService
                achievementService: achievementService
                settingsService: settingsService
                libraryService: libraryService
                onCloseOverlayRequested: overlay.closeRequested()
            }

            FooterBar {
                id: footerBar
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                anchors.margins: DmsCommon.Theme.spacingXL
                iconsPadManager: iconsPadManager
                styleTokens: styleTokens
                motionTokens: motionTokens
                i18n: i18n
                hints: navigationManager.activeHints
            }

            FocusRing {
                id: focusRing
                targetZone: layerManager.activeZone
                coordinateSpace: uiLayer
                motionTokens: motionTokens
                styleTokens: styleTokens
            }

            ErrorBanner {
                i18n: i18n
                sourcePath: slideManager.failedSource
                errorMessage: slideManager.loadError
            }
        }
    }
}
