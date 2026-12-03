pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import "../../core/shell"
import "../../components/primitives/text"
import "../../components/widgets"
import "../modals"

// Essential Settings screen: 2x2 grid of 4 FocusZone category cards opening a
// single reusable TransformSurface SettingsModal with diffed ListModel rows.
ScreenBase {
    id: root

    screenId: "settings"
    title: root.tr("nav.settings", "Settings")

    property string activeCategoryId: ""
    property Item activeModalSource: null
    property string actionFeedbackId: ""
    property string actionFeedbackText: ""

    readonly property var uiCfg: root.settingsService?.uiConfig ?? ({})
    readonly property var daemonCfg: root.settingsService?.daemonConfig ?? ({})

    Timer {
        id: feedbackTimer
        interval: 2200
        repeat: false
        onTriggered: {
            root.actionFeedbackId = ""
            root.actionFeedbackText = ""
        }
    }

    function _setFeedback(itemId, msg) {
        actionFeedbackId = itemId
        actionFeedbackText = msg
        feedbackTimer.restart()
    }

    function _cycle(options, current, delta) {
        if (!Array.isArray(options) || options.length === 0)
            return current
        const idx = options.findIndex(v => String(v) === String(current))
        const base = idx >= 0 ? idx : 0
        return options[(base + delta + options.length) % options.length]
    }

    function _openCategory(catId, sourceCard) {
        activeCategoryId = catId
        activeModalSource = sourceCard
        root.layerManager?.push("settings-modal")
    }

    function _buildAppearanceItems() {
        const theme = root.uiCfg.theme || {}
        const icons = root.uiCfg.icons || {}
        const lang = String(root.uiCfg.language || "es")
        const accent = String(theme.accentSource || "primary")
        const iconStyle = String(icons.style || "filled")
        const iconColor = String(icons.colorMode || "dms")

        return [
            {
                id: "ui_theme",
                rowType: "selector",
                label: root.tr("settings.accent_source", "Visual theme"),
                valueText: accent,
                currentValue: accent,
                options: ["primary", "secondary", "tertiary", "custom"]
            },
            {
                id: "ui_lang",
                rowType: "selector",
                label: root.tr("settings.language", "Language"),
                subtitle: root.tr("settings.language_desc", "Applies live across DuxConsole"),
                valueText: lang.toUpperCase(),
                currentValue: lang,
                options: ["es", "en"]
            },
            {
                id: "ui_icon_style",
                rowType: "selector",
                label: root.tr("settings.icon_style", "Glyph style"),
                valueText: iconStyle,
                currentValue: iconStyle,
                options: ["filled", "outline"]
            },
            {
                id: "ui_icon_color",
                rowType: "selector",
                label: root.tr("settings.icon_color_mode", "Glyph color mode"),
                valueText: iconColor,
                currentValue: iconColor,
                options: ["dms", "colored", "custom"]
            }
        ]
    }

    function _buildGamepadItems() {
        const ctrl = root.controllerService
        const gp = root.daemonCfg.gamepad || {}
        const devices = ctrl && Array.isArray(ctrl.devices) ? ctrl.devices : []
        const deviceIds = devices.map(d => String(d.id || d.device_id || "")).filter(Boolean)
        const activeDevId = ctrl?.deviceId || (deviceIds[0] || "")
        const activeDevLabel = ctrl && ctrl.padConnected && ctrl.deviceName
            ? ctrl.deviceName
            : root.tr("settings.no_pad", "No active gamepad")

        const profiles = ctrl && Array.isArray(ctrl.profiles) && ctrl.profiles.length > 0
            ? ctrl.profiles
            : ["none", "xbox360", "xboxone", "ps3", "keyboard", "mouse"]
        const activeProfile = ctrl?.profile || "none"
        const autosleepMins = Number(gp.auto_sleep_minutes ?? 10)
        const paused = Boolean(root.settingsService?.autosleepPaused)
        const mouseSens = Number(gp.mouse_sensitivity ?? 15)
        const padConnected = Boolean(ctrl && ctrl.padConnected)

        return [
            {
                id: "gp_device",
                rowType: "selector",
                label: root.tr("settings.active_pad", "Active gamepad"),
                valueText: activeDevLabel,
                currentValue: activeDevId,
                options: deviceIds,
                enabled: deviceIds.length > 0
            },
            {
                id: "gp_profile",
                rowType: "selector",
                label: root.tr("settings.virtual_profile", "Virtual profile"),
                valueText: activeProfile,
                currentValue: activeProfile,
                options: profiles
            },
            {
                id: "gp_autosleep",
                rowType: "stepper",
                label: root.tr("settings.autosleep_minutes", "Auto-sleep (min)"),
                subtitle: root.tr("settings.autosleep_desc", "0 = disabled"),
                value: autosleepMins,
                min: 0,
                max: 60,
                step: 5,
                valueText: autosleepMins === 0 ? root.tr("settings.off", "Off") : `${autosleepMins} min`
            },
            {
                id: "gp_autosleep_pause",
                rowType: "toggle",
                label: root.tr("settings.autosleep_pause", "Pause auto-sleep"),
                checked: paused
            },
            {
                id: "gp_mouse_sens",
                rowType: "stepper",
                label: root.tr("settings.mouse_sensitivity", "Virtual mouse sensitivity"),
                value: mouseSens,
                min: 1,
                max: 50,
                step: 1,
                valueText: String(Math.round(mouseSens))
            },
            {
                id: "gp_rumble",
                rowType: "action",
                label: root.tr("settings.test_rumble", "Test rumble"),
                actionLabel: root.tr("settings.run", "Run"),
                feedbackText: root.actionFeedbackId === "gp_rumble" ? root.actionFeedbackText : "",
                enabled: padConnected
            },
            {
                id: "gp_release",
                rowType: "action",
                label: root.tr("settings.emergency_release", "Emergency release"),
                subtitle: root.tr("settings.emergency_release_desc", "Drop EVIOCGRAB and virtual passthrough"),
                actionLabel: root.tr("settings.execute", "Release"),
                feedbackText: root.actionFeedbackId === "gp_release" ? root.actionFeedbackText : "",
                enabled: Boolean(root.settingsService?.connected)
            }
        ]
    }

    function _buildCapturesItems() {
        const cap = root.daemonCfg.capture || {}
        const outputs = root.windowManager && Array.isArray(root.windowManager.outputs)
            ? root.windowManager.outputs
            : []
        const outputNames = [""].concat(outputs.map(o => String(o.name || o.id || "")).filter(Boolean))
        const currentOut = String(cap.screenshot_output || "")

        const shotMode = String(cap.screenshot_mode || "full")
        const quality = String(cap.quality || "high")
        const fps = Number(cap.fps ?? 60)
        const codec = String(cap.codec || "h264")
        const audioMode = String(cap.audio || "default_output")
        const replaySec = Number(cap.replay_sec ?? 30)

        return [
            {
                id: "cap_screenshot_mode",
                rowType: "selector",
                label: root.tr("settings.screenshot_mode", "Screenshot mode"),
                valueText: shotMode,
                currentValue: shotMode,
                options: ["full", "window", "all", "output"]
            },
            {
                id: "cap_screenshot_output",
                rowType: "selector",
                label: root.tr("settings.screenshot_output", "Capture monitor"),
                valueText: currentOut !== "" ? currentOut : root.tr("settings.auto", "Auto"),
                currentValue: currentOut,
                options: outputNames
            },
            {
                id: "cap_quality",
                rowType: "selector",
                label: root.tr("settings.cap_quality", "Recording quality"),
                valueText: quality,
                currentValue: quality,
                options: ["medium", "high", "very_high", "ultra"]
            },
            {
                id: "cap_fps",
                rowType: "selector",
                label: root.tr("settings.cap_fps", "Frame rate"),
                valueText: `${fps} FPS`,
                currentValue: fps,
                options: [30, 60, 120]
            },
            {
                id: "cap_codec",
                rowType: "selector",
                label: root.tr("settings.cap_codec", "Video codec"),
                valueText: codec.toUpperCase(),
                currentValue: codec,
                options: ["h264", "hevc"]
            },
            {
                id: "cap_audio",
                rowType: "selector",
                label: root.tr("settings.cap_audio", "Capture audio"),
                valueText: audioMode,
                currentValue: audioMode,
                options: ["default_output", "none"]
            },
            {
                id: "cap_replay_sec",
                rowType: "stepper",
                label: root.tr("settings.cap_replay_sec", "Replay buffer (sec)"),
                value: replaySec,
                min: 15,
                max: 120,
                step: 15,
                valueText: `${Math.round(replaySec)} s`
            }
        ]
    }

    function _buildSystemItems() {
        const sup = root.daemonCfg.supervisor || {}
        const gmPause = sup.game_mode_pause !== false
        const compName = String(root.windowManager?.backend || "noop")
        const compStatus = String(root.windowManager?.status || "unavailable")
        const connected = Boolean(root.settingsService?.connected)
        const running = Boolean(root.settingsService?.doctorRunning)

        return [
            {
                id: "sys_gm_pause",
                rowType: "toggle",
                label: root.tr("settings.game_mode_pause", "Pause background in Game Mode"),
                checked: gmPause
            },
            {
                id: "sys_compositor",
                rowType: "info",
                label: root.tr("settings.compositor", "Compositor"),
                valueText: `${compName} (${compStatus})`
            },
            {
                id: "sys_ipc",
                rowType: "info",
                label: root.tr("settings.info_daemon", "dconsole IPC"),
                valueText: connected
                    ? root.tr("settings.connected", "Connected")
                    : root.tr("settings.disconnected", "Disconnected"),
                statusColor: connected
                    ? (root.styleTokens ? root.styleTokens.m3Primary : Theme.primary)
                    : (root.styleTokens ? root.styleTokens.errorColor : Theme.error)
            },
            {
                id: "sys_doctor",
                rowType: "action",
                label: root.tr("settings.run_doctor", "Run diagnostics (dconsole doctor)"),
                actionLabel: running ? root.tr("settings.running", "Running…") : root.tr("settings.run", "Run"),
                feedbackText: root.actionFeedbackId === "sys_doctor" ? root.actionFeedbackText : "",
                enabled: !running
            }
        ]
    }

    readonly property var modalItems: {
        switch (activeCategoryId) {
        case "appearance": return _buildAppearanceItems()
        case "gamepad": return _buildGamepadItems()
        case "captures": return _buildCapturesItems()
        case "system": return _buildSystemItems()
        default: return []
        }
    }

    readonly property string modalTitle: {
        switch (activeCategoryId) {
        case "appearance": return root.tr("settings.cat_duxconsole", "Appearance & Language")
        case "gamepad": return root.tr("settings.cat_gamepad", "Gamepad & Control")
        case "captures": return root.tr("settings.cat_captures", "Captures & Replay")
        case "system": return root.tr("settings.cat_dconsole", "System & Overlay")
        default: return ""
        }
    }

    readonly property string modalSubtitle: {
        switch (activeCategoryId) {
        case "appearance": return root.tr("settings.sub_duxconsole", "Theme, language and button glyphs")
        case "gamepad": return root.tr("settings.sub_gamepad", "Active device, virtual profile, sleep and haptics")
        case "captures": return root.tr("settings.sub_captures", "Screenshot mode, quality, FPS and replay")
        case "system": return root.tr("settings.sub_dconsole", "Game Mode, environment status and diagnostics")
        default: return ""
        }
    }

    function handleSelectorStepped(itemId, delta, itemData) {
        const svc = root.settingsService
        const ctrl = root.controllerService
        if (!svc)
            return
        const opts = itemData?.options || []
        const next = _cycle(opts, itemData?.currentValue, delta)

        switch (itemId) {
        case "ui_theme":
            svc.updateUiConfig(cfg => {
                if (!cfg.theme) cfg.theme = {}
                cfg.theme.accentSource = String(next)
            })
            break
        case "ui_lang":
            svc.updateUiConfig(cfg => { cfg.language = String(next) })
            break
        case "ui_icon_style":
            svc.updateUiConfig(cfg => {
                if (!cfg.icons) cfg.icons = {}
                cfg.icons.style = String(next)
            })
            break
        case "ui_icon_color":
            svc.updateUiConfig(cfg => {
                if (!cfg.icons) cfg.icons = {}
                cfg.icons.colorMode = String(next)
            })
            break
        case "gp_device":
            if (ctrl && next)
                ctrl.selectDevice(String(next))
            break
        case "gp_profile":
            if (ctrl && next)
                ctrl.setProfile(String(next))
            break
        case "cap_screenshot_mode":
            svc.patchDaemonConfig({ capture: { screenshot_mode: String(next) } })
            break
        case "cap_screenshot_output":
            svc.patchDaemonConfig({ capture: { screenshot_output: String(next) } })
            break
        case "cap_quality":
            svc.patchDaemonConfig({ capture: { quality: String(next) } })
            break
        case "cap_fps":
            svc.patchDaemonConfig({ capture: { fps: Number(next) } })
            break
        case "cap_codec":
            svc.patchDaemonConfig({ capture: { codec: String(next) } })
            break
        case "cap_audio":
            svc.patchDaemonConfig({ capture: { audio: String(next) } })
            break
        }
    }

    function handleStepperChanged(itemId, nextValue) {
        const svc = root.settingsService
        if (!svc)
            return
        switch (itemId) {
        case "gp_autosleep":
            svc.patchDaemonConfigDebounced({ gamepad: { auto_sleep_minutes: Math.round(nextValue) } })
            break
        case "gp_mouse_sens":
            svc.patchDaemonConfigDebounced({ gamepad: { mouse_sensitivity: Math.round(nextValue) } })
            break
        case "cap_replay_sec":
            svc.patchDaemonConfigDebounced({ capture: { replay_sec: Math.round(nextValue) } })
            break
        }
    }

    function handleToggleFlipped(itemId, nextChecked) {
        const svc = root.settingsService
        if (!svc)
            return
        switch (itemId) {
        case "gp_autosleep_pause":
            svc.toggleAutosleep()
            break
        case "sys_gm_pause":
            svc.patchDaemonConfig({ supervisor: { game_mode_pause: nextChecked } })
            break
        }
    }

    function handleActionTriggered(itemId) {
        const svc = root.settingsService
        const ctrl = root.controllerService
        if (itemId === "gp_rumble" && ctrl) {
            ctrl.rumble({ strong: 0.6, weak: 0.4, durationMs: 220 })
            _setFeedback("gp_rumble", root.tr("settings.rumble_sent", "Rumble pulse sent"))
        } else if (itemId === "gp_release" && ctrl) {
            ctrl.release()
            _setFeedback("gp_release", root.tr("settings.released", "Gamepad released"))
        } else if (itemId === "sys_doctor" && svc) {
            svc.runDoctor()
            _setFeedback("sys_doctor", root.tr("settings.doctor_started", "Running diagnostics…"))
        }
    }

    Column {
        anchors.fill: parent
        spacing: Theme.spacingL

        DisplayTitle {
            id: headerTitle
            text: root.title
            styleTokens: root.styleTokens
        }

        Grid {
            id: cardGrid
            width: parent.width
            height: Math.max(360, parent.height - headerTitle.height - Theme.spacingL)
            columns: 2
            rows: 2
            columnSpacing: Theme.spacingL
            rowSpacing: Theme.spacingL

            readonly property real cardWidth: (width - columnSpacing) / 2
            readonly property real cardHeight: (height - rowSpacing) / 2

            SettingsCategoryCard {
                id: cardAppearance
                width: cardGrid.cardWidth
                height: cardGrid.cardHeight
                zoneId: "settings-card-appearance"
                layerManager: root.layerManager
                navigationManager: root.navigationManager
                styleTokens: root.styleTokens
                motionTokens: root.motionTokens
                defaultFocus: true
                navRight: cardGamepad
                navDown: cardCaptures
                title: root.tr("settings.cat_duxconsole", "Appearance & Language")
                subtitle: root.tr("settings.sub_duxconsole", "Theme, language and glyphs")
                iconSource: Qt.resolvedUrl("../../assets/icons/settings/palette.svg")
                actionHints: [
                    { action: "I.Accept", labelKey: "hints.accept", fallback: "Open" },
                    { action: "I.ActionOption.L", labelKey: "hints.cycle", fallback: "Theme" },
                    { action: "I.Refuse", labelKey: "hints.back", fallback: "Close" }
                ]
                summaryItems: [
                    { label: root.tr("settings.accent_source", "Theme"), value: String(root.uiCfg.theme?.accentSource || "primary") },
                    { label: root.tr("settings.language", "Language"), value: String(root.uiCfg.language || "es").toUpperCase() },
                    { label: root.tr("settings.icon_style", "Glyphs"), value: String(root.uiCfg.icons?.style || "filled") }
                ]
                onOpenRequested: root._openCategory("appearance", cardAppearance)
                onQuickActionRequested: delta => {
                    const cur = String(root.uiCfg.theme?.accentSource || "primary")
                    const next = root._cycle(["primary", "secondary", "tertiary", "custom"], cur, delta)
                    root.settingsService?.updateUiConfig(cfg => {
                        if (!cfg.theme) cfg.theme = {}
                        cfg.theme.accentSource = next
                    })
                }
            }

            SettingsCategoryCard {
                id: cardGamepad
                width: cardGrid.cardWidth
                height: cardGrid.cardHeight
                zoneId: "settings-card-gamepad"
                layerManager: root.layerManager
                navigationManager: root.navigationManager
                styleTokens: root.styleTokens
                motionTokens: root.motionTokens
                navLeft: cardAppearance
                navDown: cardSystem
                title: root.tr("settings.cat_gamepad", "Gamepad & Control")
                subtitle: root.tr("settings.sub_gamepad", "Profile, sleep and haptics")
                iconSource: Qt.resolvedUrl("../../assets/icons/settings/sports_esports.svg")
                actionHints: [
                    { action: "I.Accept", labelKey: "hints.accept", fallback: "Open" },
                    { action: "I.ActionOption.L", labelKey: "settings.autosleep_pause", fallback: "Pause sleep" },
                    { action: "I.Refuse", labelKey: "hints.back", fallback: "Close" }
                ]
                summaryItems: [
                    {
                        label: root.tr("settings.active_pad", "Controller"),
                        value: root.controllerService?.padConnected
                            ? (root.controllerService.deviceName || "Gamepad")
                            : root.tr("settings.no_pad", "Disconnected")
                    },
                    { label: root.tr("settings.virtual_profile", "Profile"), value: String(root.controllerService?.profile || "none") },
                    { label: root.tr("settings.autosleep_minutes", "Auto-sleep"), value: `${Number(root.daemonCfg.gamepad?.auto_sleep_minutes ?? 10)} min` }
                ]
                onOpenRequested: root._openCategory("gamepad", cardGamepad)
                onQuickActionRequested: () => root.settingsService?.toggleAutosleep()
            }

            SettingsCategoryCard {
                id: cardCaptures
                width: cardGrid.cardWidth
                height: cardGrid.cardHeight
                zoneId: "settings-card-captures"
                layerManager: root.layerManager
                navigationManager: root.navigationManager
                styleTokens: root.styleTokens
                motionTokens: root.motionTokens
                navUp: cardAppearance
                navRight: cardSystem
                title: root.tr("settings.cat_captures", "Captures & Replay")
                subtitle: root.tr("settings.sub_captures", "Quality, FPS and replay buffer")
                iconSource: Qt.resolvedUrl("../../assets/icons/settings/videocam.svg")
                actionHints: [
                    { action: "I.Accept", labelKey: "hints.accept", fallback: "Open" },
                    { action: "I.Refuse", labelKey: "hints.back", fallback: "Close" }
                ]
                summaryItems: [
                    { label: root.tr("settings.screenshot_mode", "Screenshot"), value: String(root.daemonCfg.capture?.screenshot_mode || "full") },
                    { label: root.tr("settings.cap_quality", "Recording"), value: `${String(root.daemonCfg.capture?.quality || "high")} · ${Number(root.daemonCfg.capture?.fps ?? 60)} FPS` },
                    { label: root.tr("settings.cap_replay_sec", "Replay"), value: `${Number(root.daemonCfg.capture?.replay_sec ?? 30)} s` }
                ]
                onOpenRequested: root._openCategory("captures", cardCaptures)
            }

            SettingsCategoryCard {
                id: cardSystem
                width: cardGrid.cardWidth
                height: cardGrid.cardHeight
                zoneId: "settings-card-system"
                layerManager: root.layerManager
                navigationManager: root.navigationManager
                styleTokens: root.styleTokens
                motionTokens: root.motionTokens
                navUp: cardGamepad
                navLeft: cardCaptures
                title: root.tr("settings.cat_dconsole", "System & Overlay")
                subtitle: root.tr("settings.sub_dconsole", "Game Mode and environment")
                iconSource: Qt.resolvedUrl("../../assets/icons/settings/settings.svg")
                actionHints: [
                    { action: "I.Accept", labelKey: "hints.accept", fallback: "Open" },
                    { action: "I.Refuse", labelKey: "hints.back", fallback: "Close" }
                ]
                summaryItems: [
                    {
                        label: root.tr("settings.game_mode_pause", "Game Mode pause"),
                        value: root.daemonCfg.supervisor?.game_mode_pause !== false
                            ? root.tr("settings.on", "On")
                            : root.tr("settings.off", "Off")
                    },
                    { label: root.tr("settings.compositor", "Compositor"), value: String(root.windowManager?.backend || "noop") },
                    {
                        label: root.tr("settings.info_daemon", "dconsole"),
                        value: root.settingsService?.connected
                            ? root.tr("settings.connected", "Connected")
                            : root.tr("settings.disconnected", "Disconnected")
                    }
                ]
                onOpenRequested: root._openCategory("system", cardSystem)
            }
        }
    }

    SettingsModal {
        id: settingsModal
        sourceItem: root.activeModalSource
        categoryId: root.activeCategoryId
        categoryTitle: root.modalTitle
        categorySubtitle: root.modalSubtitle
        items: root.modalItems
        restartRequired: Boolean(root.settingsService?.restartRequired)
        restartFields: root.settingsService?.restartFields ?? []
        layerManager: root.layerManager
        navigationManager: root.navigationManager
        iconsPadManager: root.iconsPadManager
        styleTokens: root.styleTokens
        motionTokens: root.motionTokens
        i18n: root.i18n
        onSelectorStepped: (itemId, delta, itemData) => root.handleSelectorStepped(itemId, delta, itemData)
        onStepperChanged: (itemId, nextValue, _) => root.handleStepperChanged(itemId, nextValue)
        onToggleFlipped: (itemId, nextChecked, _) => root.handleToggleFlipped(itemId, nextChecked)
        onActionTriggered: (itemId, _) => root.handleActionTriggered(itemId)
    }
}
