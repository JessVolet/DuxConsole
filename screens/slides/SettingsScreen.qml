pragma ComponentBehavior: Bound
import QtQuick
import qs.Common
import "../../core/shell"
import "../../components/widgets"

// Settings screen: 5-category rail on the left (Gamepad, Captures, DuxConsole,
// dconsole, Info) and scrollable options panel on the right.
ScreenBase {
    id: root
    screenId: "settings"
    title: root.tr("nav.settings", "Settings")

    property string selectedCategory: "gamepad"

    readonly property var daemonConfig: root.settingsService ? root.settingsService.daemonConfig : ({})
    readonly property var uiConfig: root.settingsService ? root.settingsService.uiConfig : ({})
    readonly property bool daemonConnected: root.settingsService ? root.settingsService.connected : false
    readonly property var doctorChecks: root.settingsService ? root.settingsService.doctorChecks : []
    readonly property bool doctorRunning: root.settingsService ? root.settingsService.doctorRunning : false

    readonly property var categories: [
        { id: "gamepad", icon: "capture_game", label: root.tr("settings.cat_gamepad", "Gamepad"), subtitle: root.tr("settings.sub_gamepad", "Virtual profile, sleep, shortcuts & haptics") },
        { id: "captures", icon: "capture_screenshot", label: root.tr("settings.cat_captures", "Captures"), subtitle: root.tr("settings.sub_captures", "Recording quality, replay buffer & vault") },
        { id: "duxconsole", icon: "settings", label: root.tr("settings.cat_duxconsole", "DuxConsole"), subtitle: root.tr("settings.sub_duxconsole", "Language, theme, animations & glyphs") },
        { id: "dconsole", icon: "capture_replay", label: root.tr("settings.cat_dconsole", "dconsole"), subtitle: root.tr("settings.sub_dconsole", "Daemon health check & integrations") },
        { id: "info", icon: "achievements", label: root.tr("settings.cat_info", "Information"), subtitle: root.tr("settings.sub_info", "Versions, hardware & paths") }
    ]

    readonly property var activeCategoryMeta: categories.find(c => c.id === selectedCategory) ?? categories[0]

    function _cycle(options, current, delta) {
        if (!options || options.length === 0)
            return current
        const idx = options.indexOf(current)
        if (idx < 0)
            return options[0]
        return options[(idx + delta + options.length) % options.length]
    }

    function _formatShortcuts(list) {
        if (!Array.isArray(list) || list.length === 0)
            return root.tr("settings.none", "None")
        return list.map(s => (s.button ?? "?") + "→" + (s.action ?? s.shortcut_action ?? "?")).join(", ")
    }

    readonly property var activeItems: {
        const gp = daemonConfig?.gamepad ?? ({})
        const cap = daemonConfig?.capture ?? ({})
        const sup = daemonConfig?.supervisor ?? ({})
        const disc = daemonConfig?.discord ?? ({})
        const creds = daemonConfig?.credentials ?? ({})
        const ui = uiConfig ?? ({})
        const anim = ui.animations ?? ({})
        const th = ui.theme ?? ({})
        const ic = ui.icons ?? ({})
        const cs = root.controllerService

        if (selectedCategory === "gamepad") {
            const profList = (cs?.profiles?.length > 0) ? cs.profiles : ["xbox", "xbox360", "ds4", "generic", "desktop"]
            const activeProf = cs?.profile || "xbox"
            const sleepMin = Number(gp.auto_sleep_minutes ?? 1)
            const paused = root.settingsService?.autosleepPaused === true
            return [
                {
                    id: "gp-device",
                    label: root.tr("settings.active_pad", "Active gamepad"),
                    subtitle: cs?.devicePath || root.tr("settings.no_pad", "No active gamepad"),
                    value: cs?.padConnected ? (cs.deviceName || cs.device) : root.tr("settings.disconnected", "Disconnected"),
                    readOnly: true
                },
                {
                    id: "gp-profile",
                    label: root.tr("settings.virtual_profile", "Virtual profile"),
                    subtitle: profList.join(" · "),
                    value: activeProf,
                    cyclable: true,
                    disabled: !root.daemonConnected
                },
                {
                    id: "gp-autosleep-min",
                    label: root.tr("settings.autosleep_minutes", "Auto-sleep timeout"),
                    subtitle: root.tr("settings.autosleep_desc", "Minutes of inactivity before disconnecting Bluetooth"),
                    value: sleepMin <= 0 ? root.tr("settings.off", "Off") : (sleepMin + " min"),
                    cyclable: true,
                    disabled: !root.daemonConnected
                },
                {
                    id: "gp-autosleep-pause",
                    label: root.tr("settings.autosleep_pause", "Pause auto-sleep"),
                    subtitle: root.tr("settings.autosleep_pause_desc", "Keep Bluetooth gamepad awake while paused"),
                    value: paused ? root.tr("settings.on", "On") : root.tr("settings.off", "Off"),
                    status: paused ? "ok" : "",
                    cyclable: true,
                    disabled: !root.daemonConnected
                },
                {
                    id: "gp-shortcuts",
                    label: root.tr("settings.guide_shortcuts", "Guide shortcuts"),
                    subtitle: _formatShortcuts(cs?.shortcuts),
                    value: String((cs?.shortcuts ?? []).length),
                    readOnly: true
                },
                {
                    id: "gp-rumble",
                    label: root.tr("settings.test_rumble", "Test rumble"),
                    subtitle: root.tr("settings.test_rumble_desc", "Send a short vibration pulse to the active gamepad"),
                    value: root.tr("settings.run", "Run"),
                    disabled: !root.daemonConnected || !cs?.padConnected
                },
                {
                    id: "gp-poweroff",
                    label: root.tr("settings.poweroff_pad", "Power off Bluetooth gamepad"),
                    subtitle: root.tr("settings.poweroff_pad_desc", "Disconnect the active wireless gamepad"),
                    value: root.tr("settings.execute", "Power off"),
                    disabled: !root.daemonConnected || !cs?.padConnected
                }
            ]
        }

        if (selectedCategory === "captures") {
            return [
                {
                    id: "cap-quality",
                    label: root.tr("settings.cap_quality", "Recording quality"),
                    subtitle: "medium · high · very_high · ultra",
                    value: String(cap.quality ?? "high"),
                    cyclable: true,
                    disabled: !root.daemonConnected
                },
                {
                    id: "cap-fps",
                    label: root.tr("settings.cap_fps", "Frame rate"),
                    subtitle: "30 · 60 · 120 FPS",
                    value: String(cap.fps ?? 60) + " FPS",
                    cyclable: true,
                    disabled: !root.daemonConnected
                },
                {
                    id: "cap-codec",
                    label: root.tr("settings.cap_codec", "Video codec"),
                    subtitle: "h264 · hevc · av1",
                    value: String(cap.codec ?? "h264"),
                    cyclable: true,
                    disabled: !root.daemonConnected
                },
                {
                    id: "cap-replay",
                    label: root.tr("settings.cap_replay_sec", "Replay buffer duration"),
                    subtitle: "15 · 30 · 60 · 120 s",
                    value: String(cap.replay_sec ?? 30) + " s",
                    cyclable: true,
                    disabled: !root.daemonConnected
                },
                {
                    id: "cap-audio",
                    label: root.tr("settings.cap_audio", "Capture audio"),
                    subtitle: "default_output · none",
                    value: String(cap.audio ?? "default_output"),
                    cyclable: true,
                    disabled: !root.daemonConnected
                },
                {
                    id: "cap-sync",
                    label: root.tr("settings.vault_sync", "Reconcile Vault index"),
                    subtitle: root.tr("settings.vault_sync_desc", "Index new captures and prune missing local files"),
                    value: root.tr("settings.run", "Run"),
                    disabled: !root.daemonConnected
                }
            ]
        }

        if (selectedCategory === "duxconsole") {
            const animEnabled = anim.enabled !== false
            return [
                {
                    id: "ui-lang",
                    label: root.tr("settings.language", "Language"),
                    subtitle: root.tr("settings.language_desc", "Applies immediately across DuxConsole"),
                    value: String(ui.language ?? "es").toUpperCase(),
                    cyclable: true
                },
                {
                    id: "ui-anim-enabled",
                    label: root.tr("settings.animations", "Animations"),
                    subtitle: root.tr("settings.animations_desc", "Enable smooth transitions and container morphs"),
                    value: animEnabled ? root.tr("settings.on", "On") : root.tr("settings.off", "Off"),
                    status: animEnabled ? "ok" : "",
                    cyclable: true
                },
                {
                    id: "ui-anim-speed",
                    label: root.tr("settings.anim_speed", "Animation speed"),
                    subtitle: "0.5x · 0.75x · 1.0x · 1.25x · 1.5x · 2.0x",
                    value: String(anim.speed ?? 1.0) + "x",
                    cyclable: true
                },
                {
                    id: "ui-accent",
                    label: root.tr("settings.accent_source", "Accent color source"),
                    subtitle: "primary · secondary · tertiary · custom",
                    value: String(th.accentSource ?? "primary"),
                    cyclable: true
                },
                {
                    id: "ui-scrim",
                    label: root.tr("settings.scrim_opacity", "Background dim (scrim)"),
                    subtitle: "0.35 · 0.50 · 0.58 · 0.72 · 0.85",
                    value: Math.round(Number(th.scrimOpacity ?? 0.58) * 100) + "%",
                    cyclable: true
                },
                {
                    id: "ui-card-opacity",
                    label: root.tr("settings.card_opacity", "Card opacity"),
                    subtitle: "0.65 · 0.78 · 0.86 · 0.95 · 1.0",
                    value: Math.round(Number(th.cardOpacity ?? 0.86) * 100) + "%",
                    cyclable: true
                },
                {
                    id: "ui-scale",
                    label: root.tr("settings.ui_scale", "Interface scale"),
                    subtitle: "0.85x · 1.0x · 1.1x · 1.2x",
                    value: String(th.scale ?? 1.0) + "x",
                    cyclable: true
                },
                {
                    id: "ui-icon-color",
                    label: root.tr("settings.icon_color_mode", "Glyph color mode"),
                    subtitle: "dms · colored · custom",
                    value: String(ic.colorMode ?? "dms"),
                    cyclable: true
                },
                {
                    id: "ui-icon-style",
                    label: root.tr("settings.icon_style", "Glyph style"),
                    subtitle: "filled · outline",
                    value: String(ic.style ?? "filled"),
                    cyclable: true
                }
            ]
        }

        if (selectedCategory === "dconsole") {
            const items = [
                {
                    id: "dc-doctor",
                    label: root.tr("settings.run_doctor", "Run diagnostics (dconsole doctor)"),
                    subtitle: root.tr("settings.run_doctor_desc", "Verify evdev, uinput, binaries and config"),
                    value: root.doctorRunning ? root.tr("settings.running", "Running…") : root.tr("settings.run", "Run"),
                    disabled: root.doctorRunning
                },
                {
                    id: "dc-gamemode-pause",
                    label: root.tr("settings.game_mode_pause", "Pause background work in Game Mode"),
                    subtitle: "supervisor.game_mode_pause",
                    value: sup.game_mode_pause === true ? root.tr("settings.on", "On") : root.tr("settings.off", "Off"),
                    status: sup.game_mode_pause === true ? "ok" : "",
                    cyclable: true,
                    disabled: !root.daemonConnected
                },
                {
                    id: "dc-discord",
                    label: root.tr("settings.discord_rpc", "Discord Rich Presence"),
                    subtitle: "discord.enabled",
                    value: disc.enabled === true ? root.tr("settings.on", "On") : root.tr("settings.off", "Off"),
                    status: disc.enabled === true ? "ok" : "",
                    cyclable: true,
                    disabled: !root.daemonConnected
                }
            ]
            for (const check of root.doctorChecks) {
                items.push({
                    id: "doc-" + String(check.name ?? ""),
                    label: "doctor · " + String(check.name ?? ""),
                    subtitle: String(check.detail ?? ""),
                    value: check.ok === true ? "OK" : "Error",
                    status: check.ok === true ? "ok" : "error",
                    readOnly: true
                })
            }
            return items
        }

        // Info category
        return [
            {
                id: "info-plugin",
                label: "DuxConsole",
                subtitle: root.tr("settings.info_plugin_desc", "Quickshell / DMS Gamepad Overlay"),
                value: "duxConsole",
                readOnly: true
            },
            {
                id: "info-daemon",
                label: root.tr("settings.info_daemon", "dconsole daemon"),
                subtitle: String(daemonConfig.config_path ?? "~/.config/dconsole/config.json"),
                value: root.daemonConnected ? root.tr("settings.connected", "Connected") : root.tr("settings.disconnected", "Disconnected"),
                status: root.daemonConnected ? "ok" : "error",
                readOnly: true
            },
            {
                id: "info-pad",
                label: root.tr("settings.info_pad", "Controller"),
                subtitle: cs?.deviceName ? (cs.deviceName + " (" + (cs.profile || "xbox") + ")") : root.tr("settings.no_pad", "No active gamepad"),
                value: cs?.padConnected ? (cs.deviceId || "OK") : "--",
                readOnly: true
            },
            {
                id: "info-videos",
                label: root.tr("settings.info_videos", "Videos folder"),
                subtitle: String(cap.output_dir ?? "--"),
                value: String(cap.mode ?? "portal"),
                readOnly: true
            },
            {
                id: "info-shots",
                label: root.tr("settings.info_shots", "Screenshots folder"),
                subtitle: String(cap.screenshot_dir ?? "--"),
                value: String(cap.screenshot_mode ?? "window"),
                readOnly: true
            },
            {
                id: "info-creds",
                label: root.tr("settings.info_creds", "Connected accounts"),
                subtitle: [
                    creds.steam_has_api_key ? "Steam" : "",
                    creds.ra_username ? ("RA: " + creds.ra_username) : "",
                    creds.sgdb_has_api_key ? "SteamGridDB" : ""
                ].filter(p => p !== "").join(" · ") || root.tr("settings.none", "None"),
                value: "API",
                readOnly: true
            }
        ]
    }

    function handleOption(item, delta) {
        if (!item || !root.settingsService)
            return
        const id = item.id
        const gp = daemonConfig?.gamepad ?? ({})
        const cap = daemonConfig?.capture ?? ({})
        const sup = daemonConfig?.supervisor ?? ({})
        const disc = daemonConfig?.discord ?? ({})

        if (id === "gp-profile") {
            const profList = (root.controllerService?.profiles?.length > 0) ? root.controllerService.profiles : ["xbox", "xbox360", "ds4", "generic", "desktop"]
            const next = _cycle(profList, root.controllerService?.profile || "xbox", delta)
            root.controllerService?.setProfile(next)
        } else if (id === "gp-autosleep-min") {
            const next = _cycle([0, 1, 5, 10, 15, 30], Number(gp.auto_sleep_minutes ?? 1), delta)
            root.settingsService.patchDaemonConfig({ gamepad: { auto_sleep_minutes: next } })
        } else if (id === "gp-autosleep-pause") {
            root.settingsService.toggleAutosleep()
        } else if (id === "gp-rumble") {
            root.controllerService?.rumble()
        } else if (id === "gp-poweroff") {
            root.controllerService?.powerOff()
        } else if (id === "cap-quality") {
            const next = _cycle(["medium", "high", "very_high", "ultra"], String(cap.quality ?? "high"), delta)
            root.settingsService.patchDaemonConfig({ capture: { quality: next } })
        } else if (id === "cap-fps") {
            const next = _cycle([30, 60, 120], Number(cap.fps ?? 60), delta)
            root.settingsService.patchDaemonConfig({ capture: { fps: next } })
        } else if (id === "cap-codec") {
            const next = _cycle(["h264", "hevc", "av1"], String(cap.codec ?? "h264"), delta)
            root.settingsService.patchDaemonConfig({ capture: { codec: next } })
        } else if (id === "cap-replay") {
            const next = _cycle([15, 30, 60, 120], Number(cap.replay_sec ?? 30), delta)
            root.settingsService.patchDaemonConfig({ capture: { replay_sec: next } })
        } else if (id === "cap-audio") {
            const next = _cycle(["default_output", "none"], String(cap.audio ?? "default_output"), delta)
            root.settingsService.patchDaemonConfig({ capture: { audio: next } })
        } else if (id === "cap-sync") {
            root.captureService?.syncVault()
        } else if (id === "ui-lang") {
            const next = _cycle(["es", "en", "auto"], String(uiConfig?.language ?? "es"), delta)
            root.settingsService.updateUiConfig(cfg => { cfg.language = next })
        } else if (id === "ui-anim-enabled") {
            root.settingsService.updateUiConfig(cfg => {
                if (!cfg.animations) cfg.animations = {}
                cfg.animations.enabled = cfg.animations.enabled === false
            })
        } else if (id === "ui-anim-speed") {
            const next = _cycle([0.5, 0.75, 1.0, 1.25, 1.5, 2.0], Number(uiConfig?.animations?.speed ?? 1.0), delta)
            root.settingsService.updateUiConfig(cfg => {
                if (!cfg.animations) cfg.animations = {}
                cfg.animations.speed = next
            })
        } else if (id === "ui-accent") {
            const next = _cycle(["primary", "secondary", "tertiary", "custom"], String(uiConfig?.theme?.accentSource ?? "primary"), delta)
            root.settingsService.updateUiConfig(cfg => {
                if (!cfg.theme) cfg.theme = {}
                cfg.theme.accentSource = next
            })
        } else if (id === "ui-scrim") {
            const next = _cycle([0.35, 0.50, 0.58, 0.72, 0.85], Number(uiConfig?.theme?.scrimOpacity ?? 0.58), delta)
            root.settingsService.updateUiConfig(cfg => {
                if (!cfg.theme) cfg.theme = {}
                cfg.theme.scrimOpacity = next
            })
        } else if (id === "ui-card-opacity") {
            const next = _cycle([0.65, 0.78, 0.86, 0.95, 1.0], Number(uiConfig?.theme?.cardOpacity ?? 0.86), delta)
            root.settingsService.updateUiConfig(cfg => {
                if (!cfg.theme) cfg.theme = {}
                cfg.theme.cardOpacity = next
            })
        } else if (id === "ui-scale") {
            const next = _cycle([0.85, 1.0, 1.1, 1.2], Number(uiConfig?.theme?.scale ?? 1.0), delta)
            root.settingsService.updateUiConfig(cfg => {
                if (!cfg.theme) cfg.theme = {}
                cfg.theme.scale = next
            })
        } else if (id === "ui-icon-color") {
            const next = _cycle(["dms", "colored", "custom"], String(uiConfig?.icons?.colorMode ?? "dms"), delta)
            root.settingsService.updateUiConfig(cfg => {
                if (!cfg.icons) cfg.icons = {}
                cfg.icons.colorMode = next
            })
        } else if (id === "ui-icon-style") {
            const next = _cycle(["filled", "outline"], String(uiConfig?.icons?.style ?? "filled"), delta)
            root.settingsService.updateUiConfig(cfg => {
                if (!cfg.icons) cfg.icons = {}
                cfg.icons.style = next
            })
        } else if (id === "dc-doctor") {
            root.settingsService.runDoctor()
        } else if (id === "dc-gamemode-pause") {
            root.settingsService.patchDaemonConfig({ supervisor: { game_mode_pause: !(sup.game_mode_pause === true) } })
        } else if (id === "dc-discord") {
            root.settingsService.patchDaemonConfig({ discord: { enabled: !(disc.enabled === true) } })
        }
    }

    Item {
        id: pageLayout
        anchors.fill: parent
        anchors.leftMargin: root.width * 0.024
        anchors.rightMargin: root.width * 0.024

        SettingsCategoryList {
            id: categoryList
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.spacingM
            width: Math.min(340, Math.max(240, parent.width * 0.24))
            categories: root.categories
            selectedId: root.selectedCategory
            defaultFocus: true
            layerManager: root.layerManager
            navigationManager: root.navigationManager
            iconsPadManager: root.iconsPadManager
            styleTokens: root.styleTokens
            motionTokens: root.motionTokens
            i18n: root.i18n
            onSelectedIdChanged: root.selectedCategory = selectedId
            onEnterOptionsRequested: optionPanel.focusZone.requestZoneFocus()
        }

        SettingsOptionPanel {
            id: optionPanel
            anchors.left: categoryList.right
            anchors.leftMargin: Theme.spacingL
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.spacingM
            categoryTitle: root.activeCategoryMeta?.label ?? ""
            categorySubtitle: root.activeCategoryMeta?.subtitle ?? ""
            items: root.activeItems
            layerManager: root.layerManager
            navigationManager: root.navigationManager
            styleTokens: root.styleTokens
            motionTokens: root.motionTokens
            i18n: root.i18n
            onBackToCategoriesRequested: categoryList.focusZone.requestZoneFocus()
            onItemTriggered: (item, delta) => root.handleOption(item, delta)
        }
    }
}
