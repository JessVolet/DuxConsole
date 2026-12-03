pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import "../../core/shell"
import "../../components/primitives/text"
import "../../components/widgets"
import "../modals"

// Settings screen (Option B): top LT/RT category pill bar + single centered
// virtualized form list with direct D-pad and pointer adjustment.
ScreenBase {
    id: root

    screenId: "settings"
    title: root.tr("nav.settings", "Settings")

    property int currentTabIndex: 0

    readonly property var categories: [
        { id: "gamepad", label: root.tr("settings.cat_gamepad", "Gamepad") },
        { id: "captures", label: root.tr("settings.cat_captures", "Captures") },
        { id: "duxconsole", label: root.tr("settings.cat_duxconsole", "DuxConsole") },
        { id: "dconsole", label: root.tr("settings.cat_dconsole", "dconsole") },
        { id: "info", label: root.tr("settings.cat_info", "Information") }
    ]

    readonly property string activeCategoryId: categories[currentTabIndex]?.id || "gamepad"
    readonly property var uiCfg: root.settingsService?.uiConfig ?? ({})
    readonly property var daemonCfg: root.settingsService?.daemonConfig ?? ({})

    screenActionHints: [
        { action: "I.ActionOption.L", labelKey: "hints.cycle", fallback: "Prev tab" },
        { action: "I.ActionOption.R", labelKey: "hints.cycle", fallback: "Next tab" },
        { action: "I.Dpad.Left", labelKey: "demo.controls_section", fallback: "Adjust" },
        { action: "I.Accept", labelKey: "hints.accept", fallback: "Select" },
        { action: "I.Refuse", labelKey: "hints.back", fallback: "Back / Close" }
    ]

    function _stepTab(delta) {
        if (categories.length === 0)
            return
        currentTabIndex = (currentTabIndex + delta + categories.length) % categories.length
        formList.requestZoneFocus()
    }

    function _cycleValue(options, current, delta) {
        if (!Array.isArray(options) || options.length === 0)
            return current
        const idx = options.indexOf(current)
        const base = idx >= 0 ? idx : 0
        return options[(base + delta + options.length) % options.length]
    }

    function _buildGamepadItems() {
        const ctrl = root.controllerService
        const gp = root.daemonCfg.gamepad || {}
        const padConnected = Boolean(ctrl && ctrl.padConnected)
        const padName = padConnected && ctrl.deviceName
            ? ctrl.deviceName
            : root.tr("settings.no_pad", "No active gamepad")
        const batText = ctrl && ctrl.hasBattery
            ? `${ctrl.batteryCapacity}%`
            : ""
        const profiles = ctrl && Array.isArray(ctrl.profiles) ? ctrl.profiles : []
        const activeProfile = ctrl?.profile || root.tr("settings.none", "None")
        const shortcuts = ctrl && Array.isArray(ctrl.shortcuts) ? ctrl.shortcuts : []
        const activeShortcut = shortcuts.length > 0 ? String(shortcuts[0]?.action || shortcuts[0] || root.tr("settings.none", "None")) : root.tr("settings.none", "None")
        const autosleepMins = Number(gp.auto_sleep_minutes ?? 10)
        const paused = Boolean(root.settingsService?.autosleepPaused)

        return [
            {
                id: "pad_status",
                type: "info",
                label: root.tr("settings.active_pad", "Active gamepad"),
                valueText: batText !== "" ? `${padName} · ${batText}` : padName
            },
            {
                id: "virtual_profile",
                type: "selector",
                label: root.tr("settings.virtual_profile", "Virtual profile"),
                valueText: activeProfile,
                currentValue: activeProfile,
                options: profiles,
                enabled: profiles.length > 0
            },
            {
                id: "autosleep_minutes",
                type: "slider",
                label: root.tr("settings.autosleep_minutes", "Auto-sleep timeout"),
                subtitle: root.tr("settings.autosleep_desc", "Minutes of inactivity before disconnecting Bluetooth"),
                value: autosleepMins,
                min: 0,
                max: 60,
                step: 5,
                valueText: `${autosleepMins} min`
            },
            {
                id: "autosleep_pause",
                type: "toggle",
                label: root.tr("settings.autosleep_pause", "Pause auto-sleep"),
                subtitle: root.tr("settings.autosleep_pause_desc", "Keep Bluetooth gamepad awake while paused"),
                checked: paused
            },
            {
                id: "guide_shortcut",
                type: "selector",
                label: root.tr("settings.guide_shortcuts", "Guide shortcuts"),
                valueText: activeShortcut,
                currentValue: activeShortcut,
                options: shortcuts,
                enabled: shortcuts.length > 0
            },
            {
                id: "test_rumble",
                type: "action",
                label: root.tr("settings.test_rumble", "Test rumble"),
                subtitle: root.tr("settings.test_rumble_desc", "Send a short vibration pulse to the active gamepad"),
                actionLabel: root.tr("settings.run", "Run"),
                enabled: padConnected
            },
            {
                id: "poweroff_pad",
                type: "action",
                label: root.tr("settings.poweroff_pad", "Power off Bluetooth gamepad"),
                subtitle: root.tr("settings.poweroff_pad_desc", "Disconnect the active wireless gamepad"),
                actionLabel: root.tr("settings.execute", "Power off"),
                enabled: padConnected
            }
        ]
    }

    function _buildCapturesItems() {
        const cap = root.daemonCfg.capture || {}
        const quality = String(cap.quality || "high")
        const fps = Number(cap.fps ?? 60)
        const codec = String(cap.codec || "h264")
        const replaySec = Number(cap.replay_seconds ?? 30)
        const capAudio = cap.capture_audio !== false

        return [
            {
                id: "cap_quality",
                type: "selector",
                label: root.tr("settings.cap_quality", "Recording quality"),
                valueText: quality,
                currentValue: quality,
                options: ["low", "medium", "high", "ultra"]
            },
            {
                id: "cap_fps",
                type: "selector",
                label: root.tr("settings.cap_fps", "Frame rate"),
                valueText: `${fps} FPS`,
                currentValue: fps,
                options: [30, 60, 120]
            },
            {
                id: "cap_codec",
                type: "selector",
                label: root.tr("settings.cap_codec", "Video codec"),
                valueText: codec.toUpperCase(),
                currentValue: codec,
                options: ["h264", "hevc", "av1"]
            },
            {
                id: "cap_replay_sec",
                type: "slider",
                label: root.tr("settings.cap_replay_sec", "Replay buffer duration"),
                value: replaySec,
                min: 15,
                max: 120,
                step: 15,
                valueText: `${replaySec} s`
            },
            {
                id: "cap_audio",
                type: "toggle",
                label: root.tr("settings.cap_audio", "Capture audio"),
                checked: capAudio
            },
            {
                id: "vault_sync",
                type: "action",
                label: root.tr("settings.vault_sync", "Reconcile Vault"),
                subtitle: root.tr("settings.vault_sync_desc", "Index new captures and prune missing files"),
                actionLabel: root.tr("settings.run", "Run")
            }
        ]
    }

    function _buildDuxConsoleItems() {
        const anim = root.uiCfg.animations || {}
        const theme = root.uiCfg.theme || {}
        const icons = root.uiCfg.icons || {}
        const lang = String(root.uiCfg.language || "es")
        const animEnabled = anim.enabled !== false
        const animSpeed = Number(anim.speed ?? 1.0)
        const accentSource = String(theme.accentSource || "primary")
        const scrimOpacity = Number(theme.scrimOpacity ?? 0.58)
        const cardOpacity = Number(theme.cardOpacity ?? 0.86)
        const uiScale = Number(theme.scale ?? 1.0)
        const iconColor = String(icons.colorMode || "dms")
        const iconStyle = String(icons.style || "filled")

        return [
            {
                id: "ui_lang",
                type: "selector",
                label: root.tr("settings.language", "Language"),
                subtitle: root.tr("settings.language_desc", "Applies live across DuxConsole"),
                valueText: lang.toUpperCase(),
                currentValue: lang,
                options: ["es", "en"]
            },
            {
                id: "ui_animations",
                type: "toggle",
                label: root.tr("settings.animations", "Animations"),
                subtitle: root.tr("settings.animations_desc", "Enable smooth transitions and container morphs"),
                checked: animEnabled
            },
            {
                id: "ui_anim_speed",
                type: "slider",
                label: root.tr("settings.anim_speed", "Animation speed"),
                value: animSpeed,
                min: 0.5,
                max: 2.0,
                step: 0.25,
                valueText: `${animSpeed.toFixed(2)}×`,
                enabled: animEnabled
            },
            {
                id: "ui_accent",
                type: "selector",
                label: root.tr("settings.accent_source", "Accent color source"),
                valueText: accentSource,
                currentValue: accentSource,
                options: ["primary", "secondary", "tertiary", "custom"]
            },
            {
                id: "ui_scrim",
                type: "slider",
                label: root.tr("settings.scrim_opacity", "Background dim (scrim)"),
                value: scrimOpacity,
                min: 0.2,
                max: 0.9,
                step: 0.05,
                valueText: `${Math.round(scrimOpacity * 100)}%`
            },
            {
                id: "ui_card_opacity",
                type: "slider",
                label: root.tr("settings.card_opacity", "Card opacity"),
                value: cardOpacity,
                min: 0.4,
                max: 1.0,
                step: 0.05,
                valueText: `${Math.round(cardOpacity * 100)}%`
            },
            {
                id: "ui_scale",
                type: "slider",
                label: root.tr("settings.ui_scale", "Interface scale"),
                value: uiScale,
                min: 0.75,
                max: 1.25,
                step: 0.05,
                valueText: `${Math.round(uiScale * 100)}%`
            },
            {
                id: "ui_icon_color",
                type: "selector",
                label: root.tr("settings.icon_color_mode", "Glyph color mode"),
                valueText: iconColor,
                currentValue: iconColor,
                options: ["dms", "colored", "custom"]
            },
            {
                id: "ui_icon_style",
                type: "selector",
                label: root.tr("settings.icon_style", "Glyph style"),
                valueText: iconStyle,
                currentValue: iconStyle,
                options: ["filled", "outline"]
            }
        ]
    }

    function _buildDconsoleItems() {
        const gm = root.daemonCfg.game_mode || {}
        const integ = root.daemonCfg.integrations || {}
        const running = Boolean(root.settingsService?.doctorRunning)
        const checks = root.settingsService?.doctorChecks || []

        const rows = [
            {
                id: "run_doctor",
                type: "action",
                label: root.tr("settings.run_doctor", "Run diagnostics (dconsole doctor)"),
                subtitle: root.tr("settings.run_doctor_desc", "Verify evdev, uinput, binaries and config"),
                actionLabel: running
                    ? root.tr("settings.running", "Running…")
                    : root.tr("settings.run", "Run"),
                enabled: !running
            },
            {
                id: "game_mode_pause",
                type: "toggle",
                label: root.tr("settings.game_mode_pause", "Pause background in Game Mode"),
                checked: Boolean(gm.pause_background)
            },
            {
                id: "discord_rpc",
                type: "toggle",
                label: root.tr("settings.discord_rpc", "Discord Rich Presence"),
                checked: Boolean(integ.discord_rpc)
            }
        ]

        for (let i = 0; i < checks.length; i++) {
            const c = checks[i]
            if (!c || typeof c !== "object")
                continue
            const ok = c.ok === true || c.status === "ok" || c.passed === true
            rows.push({
                id: `doctor_${i}_${c.name || c.id || "check"}`,
                type: "info",
                label: String(c.name || c.check || "Check"),
                subtitle: String(c.detail || c.message || ""),
                valueText: ok ? "OK" : String(c.status || "WARN"),
                statusColor: ok
                    ? (root.styleTokens ? root.styleTokens.m3Primary : Theme.primary)
                    : (root.styleTokens ? root.styleTokens.m3Error : Theme.error)
            })
        }

        return rows
    }

    function _buildInfoItems() {
        const ctrl = root.controllerService
        const cap = root.daemonCfg.capture || {}
        const connected = Boolean(root.settingsService?.connected)
        const padText = ctrl && ctrl.padConnected
            ? `${ctrl.deviceName || "Gamepad"}${ctrl.hasBattery ? ` · ${ctrl.batteryCapacity}%` : ""}`
            : root.tr("settings.disconnected", "Disconnected")
        const accounts = Array.isArray(root.daemonCfg.accounts) ? root.daemonCfg.accounts.length : 0

        return [
            {
                id: "info_plugin",
                type: "info",
                label: "DuxConsole",
                subtitle: root.tr("settings.info_plugin_desc", "ControlFriendly overlay for Quickshell / DMS"),
                valueText: "Quickshell / DMS"
            },
            {
                id: "info_daemon",
                type: "info",
                label: root.tr("settings.info_daemon", "dconsole daemon"),
                valueText: connected
                    ? root.tr("settings.connected", "Connected")
                    : root.tr("settings.disconnected", "Disconnected")
            },
            {
                id: "info_pad",
                type: "info",
                label: root.tr("settings.info_pad", "Controller"),
                valueText: padText
            },
            {
                id: "info_videos",
                type: "info",
                label: root.tr("settings.info_videos", "Videos folder"),
                valueText: String(cap.videos_dir || "~/Videos")
            },
            {
                id: "info_shots",
                type: "info",
                label: root.tr("settings.info_shots", "Screenshots folder"),
                valueText: String(cap.screenshots_dir || "~/Pictures/Screenshots")
            },
            {
                id: "info_creds",
                type: "info",
                label: root.tr("settings.info_creds", "Connected accounts"),
                valueText: String(accounts)
            }
        ]
    }

    readonly property var activeItems: {
        switch (activeCategoryId) {
        case "gamepad": return _buildGamepadItems()
        case "captures": return _buildCapturesItems()
        case "duxconsole": return _buildDuxConsoleItems()
        case "dconsole": return _buildDconsoleItems()
        case "info": return _buildInfoItems()
        default: return []
        }
    }

    function handleOptionTriggered(itemId, itemData) {
        const svc = root.settingsService
        const ctrl = root.controllerService
        if (!svc)
            return

        switch (itemId) {
        case "autosleep_pause":
            svc.toggleAutosleep()
            break
        case "test_rumble":
            if (ctrl)
                ctrl.rumble({ strong: 0.6, weak: 0.4, durationMs: 220 })
            break
        case "poweroff_pad":
            if (ctrl)
                ctrl.powerOff()
            break
        case "cap_audio":
            svc.patchDaemonConfig({ capture: { capture_audio: !(root.daemonCfg.capture?.capture_audio !== false) } })
            break
        case "vault_sync":
            if (root.captureService)
                root.captureService.syncVault()
            break
        case "ui_animations":
            svc.updateUiConfig(cfg => {
                if (!cfg.animations) cfg.animations = {}
                cfg.animations.enabled = !(cfg.animations.enabled !== false)
            })
            break
        case "run_doctor":
            svc.runDoctor()
            break
        case "game_mode_pause":
            svc.patchDaemonConfig({ game_mode: { pause_background: !Boolean(root.daemonCfg.game_mode?.pause_background) } })
            break
        case "discord_rpc":
            svc.patchDaemonConfig({ integrations: { discord_rpc: !Boolean(root.daemonCfg.integrations?.discord_rpc) } })
            break
        }
    }

    function handleSliderAdjusted(itemId, nextValue, itemData) {
        const svc = root.settingsService
        if (!svc)
            return

        switch (itemId) {
        case "autosleep_minutes":
            svc.patchDaemonConfig({ gamepad: { auto_sleep_minutes: Math.round(nextValue) } })
            break
        case "cap_replay_sec":
            svc.patchDaemonConfig({ capture: { replay_seconds: Math.round(nextValue) } })
            break
        case "ui_anim_speed":
            svc.updateUiConfig(cfg => {
                if (!cfg.animations) cfg.animations = {}
                cfg.animations.speed = nextValue
            })
            break
        case "ui_scrim":
            svc.updateUiConfig(cfg => {
                if (!cfg.theme) cfg.theme = {}
                cfg.theme.scrimOpacity = nextValue
            })
            break
        case "ui_card_opacity":
            svc.updateUiConfig(cfg => {
                if (!cfg.theme) cfg.theme = {}
                cfg.theme.cardOpacity = nextValue
            })
            break
        case "ui_scale":
            svc.updateUiConfig(cfg => {
                if (!cfg.theme) cfg.theme = {}
                cfg.theme.scale = nextValue
            })
            break
        }
    }

    function handleChoicePicked(itemId, chosenValue) {
        const svc = root.settingsService
        const ctrl = root.controllerService
        if (!svc)
            return

        switch (itemId) {
        case "virtual_profile":
            if (ctrl)
                ctrl.setProfile(String(chosenValue))
            break
        case "cap_quality":
            svc.patchDaemonConfig({ capture: { quality: String(chosenValue) } })
            break
        case "cap_fps":
            svc.patchDaemonConfig({ capture: { fps: Number(chosenValue) } })
            break
        case "cap_codec":
            svc.patchDaemonConfig({ capture: { codec: String(chosenValue) } })
            break
        case "ui_lang":
            svc.updateUiConfig(cfg => { cfg.language = String(chosenValue) })
            break
        case "ui_accent":
            svc.updateUiConfig(cfg => {
                if (!cfg.theme) cfg.theme = {}
                cfg.theme.accentSource = String(chosenValue)
            })
            break
        case "ui_icon_color":
            svc.updateUiConfig(cfg => {
                if (!cfg.icons) cfg.icons = {}
                cfg.icons.colorMode = String(chosenValue)
            })
            break
        case "ui_icon_style":
            svc.updateUiConfig(cfg => {
                if (!cfg.icons) cfg.icons = {}
                cfg.icons.style = String(chosenValue)
            })
            break
        }
    }

    function handleSelectorStepped(itemId, delta, itemData) {
        const svc = root.settingsService
        const ctrl = root.controllerService
        if (!svc)
            return

        const opts = itemData?.options || []
        switch (itemId) {
        case "virtual_profile":
            if (ctrl && opts.length > 0)
                ctrl.setProfile(_cycleValue(opts, ctrl.profile, delta))
            break
        case "cap_quality":
            svc.patchDaemonConfig({ capture: { quality: _cycleValue(opts, String(root.daemonCfg.capture?.quality || "high"), delta) } })
            break
        case "cap_fps":
            svc.patchDaemonConfig({ capture: { fps: _cycleValue(opts, Number(root.daemonCfg.capture?.fps ?? 60), delta) } })
            break
        case "cap_codec":
            svc.patchDaemonConfig({ capture: { codec: _cycleValue(opts, String(root.daemonCfg.capture?.codec || "h264"), delta) } })
            break
        case "ui_lang":
            svc.updateUiConfig(cfg => {
                cfg.language = _cycleValue(opts, String(cfg.language || "es"), delta)
            })
            break
        case "ui_accent":
            svc.updateUiConfig(cfg => {
                if (!cfg.theme) cfg.theme = {}
                cfg.theme.accentSource = _cycleValue(opts, String(cfg.theme.accentSource || "primary"), delta)
            })
            break
        case "ui_icon_color":
            svc.updateUiConfig(cfg => {
                if (!cfg.icons) cfg.icons = {}
                cfg.icons.colorMode = _cycleValue(opts, String(cfg.icons.colorMode || "dms"), delta)
            })
            break
        case "ui_icon_style":
            svc.updateUiConfig(cfg => {
                if (!cfg.icons) cfg.icons = {}
                cfg.icons.style = _cycleValue(opts, String(cfg.icons.style || "filled"), delta)
            })
            break
        }
    }

    function handleScreenAction(action, payload) {
        if (action === "I.ActionOption.L") {
            _stepTab(-1)
            return true
        }
        if (action === "I.ActionOption.R") {
            _stepTab(1)
            return true
        }
        if (action === "I.Dpad.Up" || action === "I.Dpad.Down"
                || action === "I.Dpad.Left" || action === "I.Dpad.Right"
                || action === "I.Accept") {
            return formList.handleDpad(action)
        }
        return false
    }

    Column {
        anchors.fill: parent
        spacing: Theme.spacingL

        DisplayTitle {
            id: headerTitle
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.title
            styleTokens: root.styleTokens
        }

        SettingsTabBar {
            id: tabBar
            anchors.horizontalCenter: parent.horizontalCenter
            categories: root.categories
            currentIndex: root.currentTabIndex
            styleTokens: root.styleTokens
            motionTokens: root.motionTokens
            iconsPadManager: root.iconsPadManager
            inert: formList.inert
            onTabSelected: tabIndex => {
                root.currentTabIndex = tabIndex
                formList.requestZoneFocus()
            }
        }

        SettingsFormList {
            id: formList
            width: Math.min(parent.width, 980)
            height: Math.max(200, parent.height - headerTitle.height - tabBar.height - Theme.spacingL * 2)
            anchors.horizontalCenter: parent.horizontalCenter
            layerManager: root.layerManager
            navigationManager: root.navigationManager
            styleTokens: root.styleTokens
            motionTokens: root.motionTokens
            iconsPadManager: root.iconsPadManager
            defaultFocus: true
            categoryId: root.activeCategoryId
            items: root.activeItems
            onOptionTriggered: (itemId, itemData) => root.handleOptionTriggered(itemId, itemData)
            onOptionOpened: (itemId, itemData, sourceRow) => {
                optionModal.sourceItem = sourceRow
                optionModal.itemData = itemData
                root.layerManager?.push("settings-option", { returnFocus: formList })
            }
            onSliderAdjusted: (itemId, nextValue, itemData) => root.handleSliderAdjusted(itemId, nextValue, itemData)
            onSelectorStepped: (itemId, delta, itemData) => root.handleSelectorStepped(itemId, delta, itemData)
        }
    }

    SettingsOptionModal {
        id: optionModal
        layerManager: root.layerManager
        navigationManager: root.navigationManager
        iconsPadManager: root.iconsPadManager
        styleTokens: root.styleTokens
        motionTokens: root.motionTokens
        i18n: root.i18n
        onChoicePicked: (itemId, chosenValue) => root.handleChoicePicked(itemId, chosenValue)
        onSliderChanged: (itemId, nextValue) => root.handleSliderAdjusted(itemId, nextValue, optionModal.itemData)
    }
}
