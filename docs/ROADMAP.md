# DuxConsole — Roadmap por Fases

## FASE 0 — Fundamentos y Estructura Base
- [x] Estructura modular definitiva (`core/{shell,interaction,motion}`, `components/{chrome,primitives,widgets}`, `screens/{slides,overlays,modals}`, `services/`, `locales/`, `assets/InputIcons/`).
- [x] `ConsoleDaemon.qml`, `plugin.json` y `core/shell/ConsoleOverlay.qml` (`wlr-layer-shell` fullscreen + `WlrKeyboardFocus.Exclusive`).
- [x] `core/shell/ScreenRegistry.qml`, `core/shell/SlideManager.qml`, `core/shell/ScreenBase.qml` (cache por pantalla mientras el overlay está abierto, solo la pantalla actual se conserva al cerrar y selección de pantallas ocultas por IPC).
- [x] Entrada con slide solo de la pantalla (chrome estático), surface Wayland mapeada entre aperturas y monitor enfocado dinámico; cierre con `I.Guide` (tap) o `I.Guide.Hold` (mantener).
- [x] Créditos de Kenney Input Prompts (`CREDITS.md`) y arquitectura base (`docs/ARCHITECTURE.md`).
- [x] `AGENTS.md`, `docs/SPECS.md` y `docs/ROADMAP.md`.

## FASE 1 — Núcleo de Entrada, Capas, Glifos e I18n (`core/shell` + `core/interaction`)
- [x] `core/shell/InputManager.qml` + `inputconfig.json` (teclado, mapa gamepad, holds, acordes Guide+acción, repetición controlada, recarga en caliente).
- [x] `core/interaction/LayerManager.qml` (pila de capas, `topLayer`, `focusMemory` por capa).
- [x] `core/interaction/NavigationManager.qml` (autoridad única de registro, `defaultFocus`, navegación espacial, capacidades y `activeHints`).
- [x] `core/interaction/FocusZone.qml` (D-Pad macro, LT/RT micro, `defaultFocus`, `expandable`, `actionHints`, `activated`, `secondaryTriggered`, `expandRequested`).
- [x] `core/shell/IconsPadManager.qml` + `iconsconfig.json` (34 SVGs Xbox/PS de Kenney + fallback teclado).
- [x] `core/shell/I18n.qml` + `locales/es.json` y `locales/en.json` + `"language"` en `uiconfig.json`.
- [x] Pulir `core/shell/ScreenBase.qml`: fijar `anchors.fill: parent` y centralizar helper `tr(key, fallback)` para eliminar duplicación en slides.
- [ ] Soporte opcional `lockDevice` en `core/shell/InputManager.qml` para depuración de glifos con teclado sin sobreescribir `activeDevice`.

## FASE 2 — Motor de Movimiento Configurable (`core/motion/`)
- [x] `core/motion/MotionTokens.qml` (singleton / manager conectado a `uiconfig.json`: `animationsEnabled`, `speedScale`, curvas estándar y duraciones configurables de fade in/out).
- [x] `core/shell/StyleTokens.qml` (recarga en vivo vía `uiconfig.json`: `accentColor`, `skewAngle`, `surfaceColor`, `iconTintEnabled`).
- [x] Conectar `components/chrome/FocusRing.qml` a `MotionTokens` y `StyleTokens.accentColor` (eliminar duraciones hardcodeadas).
- [x] `components/primitives/surfaces/`: `SlantedSurface.qml` y `SlantedImage.qml` (`FocusCard.qml` basada en `SlantedSurface`).
- [x] `core/motion/ContainerTransform.qml` + `ContainerGeometry.js` and reusable `TransformSurface`: anchored, reversible container transition with global tokens and bounded geometry.
- [x] Adopt `TransformSurface` in `WindowOptionsModal`, `MediaPlayerPicker` and `AudioDeviceOptions`, retaining consumer-owned input, layers and focus restoration.
- [x] `MediaPlayerModal` keeps `ContainerTransform`: `MediaPlayerExpanded` already owns its `SlantedSurface`, so wrapping it in `TransformSurface` would nest surfaces and padding. `TransformSurface` is for content without its own surface (`WindowOptionsModal`, `MediaPlayerPicker`, `AudioDeviceOptions`).
- [x] Expanded media player: Y opens a `TransformSurface` player picker, with manual/automatic selection, session pinning, inert background and focus return.
- [x] Rectangular lyrics panel with native synchronized lines and no shader mask or text shear.
- [x] Symmetric expanded media controls: top Y selector, centered Lyrics/Repeat/Shuffle row and bottom-right volume icon.
- [x] Transición slide entre pantallas en `SlideManager.qml` (desplazamiento direccional ±6% con `durationMorph` + `easingSnappy` y contenedor recortado; no necesita un archivo `SlideTransition.qml` separado).
- [x] Reapertura barata del overlay: `SlideManager` conserva solo la pantalla actual al cerrar e inyecta `screenActive` para pausar trabajo reactivo en pantallas ocultas; `WindowCarousel` omite reconstrucciones de modelo idénticas y usa `Image` simple en tarjetas `iconOnly`; `MediaPlayerCard` pausa la suscripción de letras y la marquesina fuera de pantalla.

## FASE 3 — Sistema de Diseño: Primitives y Chrome (`components/`)
- [x] `components/chrome/Bg.qml` y `components/chrome/FocusRing.qml`.
- [x] `components/primitives/glyphs/InputGlyph.qml`, `components/primitives/glyphs/CircularProgressGlyph.qml` y `components/primitives/text/TestText.qml`.
- [x] `components/primitives/buttons/`: `ActionButton.qml`, `FocusCard.qml` (`PillButton.qml`, `ToggleChip.qml` pendientes).
- [x] `components/widgets/CarouselView.qml` (escala al ancho disponible, muestra hasta seis y mantiene hasta dos en caché para fades de entrada/salida al rotar modelos mayores).
- [x] `components/primitives/sliders/`: `MediaProgressBar.qml` (`ConsoleSlider.qml`, `VolumeSlider.qml` pendientes).
- [ ] `components/primitives/text/`: `MetricLabel.qml`; [x] `DisplayTitle.qml`, `SectionTitle.qml`, `StatusMessage.qml`, `TestText.qml`.
- [ ] `components/primitives/glyphs/`: `StatusBadge.qml`, `AvatarBadge.qml`.
- [x] `components/chrome/`: `TopBar.qml` (identidad + tabs dinámicas + estado), `FooterBar.qml` + `ActionHints.qml` (tarjetas individuales abajo a la derecha), `ErrorBanner.qml`, `ModalPanel.qml`; [ ] `StatusBar.qml` dedicado si se desacopla.
- [x] Refactorizar `screens/slides/TestScreen.qml` para consumir únicamente primitives, `ActionHints` y un modal reutilizable (0 UI inline).

## FASE 4 — Servicios del Sistema (`services/` — Integración DMS)
- [x] AudioControlService + AudioDevicePreferences: normalized application/output/input targets, volume/mute, activation and persistent independent multi-pin ordering.
- [x] `services/DconsoleBridge.qml`: cliente único v1 (`sendCommand` con `id`, respuestas correlacionadas, eventos por `topic`, timeout y compatibilidad legacy).
- [x] `services/ControllerService.qml`: estado del mando, perfiles, remap, shortcuts, rumble, LED, power-off, autosleep y batería.
- [x] `services/WindowManager.qml`: adaptador de `compositor.state`/`compositor.*_changed` y acciones `window.*`; IDs de ventana y workspace en `string`; sin socket Niri propio.
- [x] `services/WindowIconProvider.qml`: resolución de iconos XDG inyectada desde el Composition Root.
- [x] `services/MediaService.qml` y `services/CavaService.qml`: adaptador MPRIS real (`Quickshell.Services.Mpris`) y espectro Cava bajo demanda para el reproductor expandido.
- [ ] `services/SystemServices.qml`: wrapper limpio sobre `qs.Services` (`AudioService`, `BrightnessService`, `BluetoothService`, `NightModeService`, `PowerProfileWatcher`, `MprisController`).
- [ ] `services/StartupCheck.qml`: validación de dependencias opcionales (`dconsole` daemon, InputPlumber, `gpu-screen-recorder`).

## FASE 5 — Widgets y Pantallas Reales

Diseño de componentes del launcher y Capturas: [LAUNCHER_COMPONENTS.md](LAUNCHER_COMPONENTS.md). (`components/widgets/` + `screens/`)
- [x] Sound screen in Home's layout language: shared MediaPlayerCard enlarged on the top-right rail, adaptive output/input device lists below it, app mixer as a bottom CarouselView and the knob stage on the left.
- [x] Angular 270-degree knob controller with configurable deadzone/hysteresis, target rearming and R3 mute; frontend normalized-axis receiver.
- [x] Right-stick axis production in the separate dconsole daemon (ABS_X/Y/RX/RY normalized, sent only while grabbed, released on disconnect/failure).
- [x] Verify real stick control with a physical pad: axes reach the daemon only while grabbed, a second reader of the device receives nothing, app volume follows the stick and R3 mutes without changing volume. Physical hotplug/reconnect remains covered only by unit tests.
- [x] Widgets (`components/widgets/`): `CarouselView.qml`, `WindowCarousel.qml`, `CarouselActionAnchor.qml`, `WindowActionsPanel.qml`, `WindowInfoCard.qml`, `WindowInfoCards.qml`, `MediaPlayerCard.qml`, `MediaPlayerExpanded.qml`, `MediaLyricsPanel.qml`, `audio/AppVolumeMixer.qml`, `audio/AudioOutputSelector.qml`, `audio/AudioInputSelector.qml`; [ ] `CaptureControls.qml`, `DiscordStatusCard.qml`, `AchievementCard.qml`.
- [ ] Modales (`screens/modals/`): `WindowGridModal.qml`, `DeviceGridModal.qml`, `ConfirmDialog.qml`; [x] `WindowOptionsModal.qml`, `MediaPlayerModal.qml`, `MediaPlayerPicker.qml`; `ItemOptionsModal.qml` retirado por no tener consumidores.
- [ ] Perilla de volumen multimedia controlada con stick derecho en `MediaPlayerExpanded.qml` (icono reservado).
- [ ] Ruedas Orbitales (`screens/overlays/`): `OrbitalMenu.qml` (`SystemWheel` con acorde `I.Guide + I.ActionSlide.L`, `QuickWheel` con `I.Guide + I.ActionSlide.R`; el hold de Guía cierra el overlay).
- [ ] Slides (`screens/slides/`):
  - [x] `HomeScreen.qml` (título/descripción de ventana seleccionada, carrusel `iconOnly` centrado abajo y `MediaPlayerCard` abajo a la derecha).
  - [x] `CapturesScreen.qml` (galería en L con cursor fijo y selección ampliada, vista previa expandible, acciones de captura/grabación/replay 30s y opciones de favorito/álbum conectadas a `dconsole` vía `CaptureService`).
  - [x] `AchievementsScreen.qml` (portada del juego con cambio de juego LT/RT, panel de detalle del logro seleccionado y grid virtualizado de iconos cacheados desde `dconsole` vía `AchievementService`).
  - [x] `SettingsScreen.qml` (5 categorías: Mando, Capturas, DuxConsole con recarga en vivo de `uiconfig.json`, `dconsole` con `doctor` y configuración, e Información del sistema).
  - [x] `AudioScreen.qml` (dispositivos salida/entrada independientes con LT/RT y activación con A, mezclador vertical por app y perilla reutilizable).
  - [ ] `LauncherScreen.qml` (biblioteca Steam + ROMs + estado ProtonDB/SteamDB).
  - [ ] `AchievementsScreen.qml` (logros Steam + RetroAchievements).
  - [ ] `SettingsScreen.qml` (idioma en vivo, velocidad/toggle de animaciones, perfiles de mando, remapeo).

## FASE 6 — Backend `dconsole` en Go (CLI + Daemon `systemd --user`)
- [x] Proyecto Go `dconsole` con CLI (`daemon`, `controller`, `gamepad`, `capture`, `library`, `social`, `config`) y unidad `systemd --user` (`Restart=on-failure`).
- [x] Perfiles virtuales, remap por dispositivo, shortcuts Guide, telemetría, rumble/LED y power-off.
- [x] Mecanismo **Fail-Safe** sobre Unix Socket: liberación instantánea del mando al desconectarse Quickshell.
- [x] Protocolo v1 con `id`, respuestas correlacionadas y eventos por `topic`, manteniendo la capa legacy.
- [x] Compositor Niri/Hyprland con `compositor.state`, eventos y acciones `window.*`.
- [x] Captura/Vault, biblioteca, sesiones, QuickPlay, Steam/RA/SteamGridDB, social DxViolet, hooks y logs.
- [ ] Consumir en el plugin las fases 3–5 de [`DCONSOLE_MIGRATION.md`](DCONSOLE_MIGRATION.md): sesiones/launcher, game mode, capturas, biblioteca, logros y social.
