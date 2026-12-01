# AGENTS.md — Reglas de Ingeniería para `DuxConsole`

Guía operativa estricta para cualquier agente de código o desarrollador que trabaje en `quickshell/dms-plugins/DuxConsole/`.

---

## 1. Regla Anti-UI Inline (Modularidad Estricta)

- **Prohibido** construir botones, tarjetas, barras de hints o modales inline con `StyledRect`/`StyledText`/`Row` repetidos dentro de `screens/slides/`, `screens/modals/` o `screens/overlays/`.
- Las pantallas (`screens/`) **solo** ensamblan `components/widgets/` y `components/primitives/`, enlazan datos de `services/` y conectan vecinos de `FocusZone` (`navUp`, `navDown`, `navLeft`, `navRight`).
- Si una pantalla necesita un control que aún no existe (botón, tarjeta, slider, barra de hints, modal), **primero** se crea el componente reutilizable en `components/primitives/`, `components/chrome/`, `components/widgets/` o `screens/modals/`, y luego se consume desde la pantalla.

---

## 2. Regla de Cero Hardcodeo (Data-Driven)

- **Teclas y botones** → `inputconfig.json` vía `core/shell/InputManager.qml`.
- **Iconos y glifos** → `iconsconfig.json` + `assets/InputIcons/` vía `core/shell/IconsPadManager.qml` y `components/primitives/glyphs/InputGlyph.qml`. Los iconos de interfaz (no de entrada) viven en `iconsconfig.ui` y se resuelven con `resolveUiName()`/`resolveUiIcon()`; no se admiten glifos literales como `♪` o `⛶` en producción.
- **Textos visibles** → `locales/<lang>.json` vía `core/shell/I18n.qml` (`tr(key, fallback)` en `ScreenBase`).
- **Tiempos y curvas de animación** → `uiconfig.json` vía `core/motion/MotionTokens.qml` / `MotionManager` (respetando siempre `animations.enabled` y `animations.speed`).

---

## 3. Dirección de Dependencias (Inmutable)

```text
screens/               ──▶ components/, core/, services/
components/widgets/    ──▶ components/primitives/, core/interaction/, core/motion/
components/primitives/ ──▶ core/motion/, qs.Common, qs.Widgets
core/                  ──▶ (NUNCA importa components/, screens/ ni services/)
```

- **Única excepción permitida**: `core/shell/ConsoleOverlay.qml` actúa como *Composition Root* y puede importar `../../components/chrome` (para montar `Bg` y `FocusRing`) y `../../services` (para conectar `DconsoleBridge`).

---

## 4. Filosofía ControlFriendly

- **Macro-navegación** entre zonas/secciones: `I.Dpad.*`.
- **Micro-navegación rápida** dentro de listas, carruseles o selectores: `I.ActionOption.L` / `I.ActionOption.R` (`LT`/`RT`) sin robar la cruceta.
- **Expansión a vista completa**: `I.Select` empuja una capa al `LayerManager` (activando la regla `inert` sobre la capa inferior), donde `I.Dpad.*` toma el control total y `I.Refuse` ejecuta `pop()` restaurando el foco exacto de origen.

---

## 5. Flujo de Trabajo y Validación Obligatoria

### 5.1 Reglas de ejecución de tests (duras)

- **Prohibido ejecutar tests durante el desarrollo de un módulo.** Mientras se
  trabaja solo se permite `scripts/qmllint.sh`; no abre ventanas ni toca el
  escritorio.
- Los tests se ejecutan **una sola vez al cerrar el módulo**, nunca en cada
  iteración, nunca en bucles de reintento y nunca “para ver si ya pasó”.
- **Toda ejecución de `qmltestrunner` debe ser con `QT_QPA_PLATFORM=offscreen`**
  (`QT_QPA_PLATFORMTHEME=` y `QT_QUICK_CONTROLS_STYLE=Basic`). Sin eso abre
  ventanas reales sobre el escritorio del usuario: está prohibido.
- Usar siempre `scripts/run-tests.sh fast|full`; no invocar `qmltestrunner`
  directamente. El script fuerza `offscreen`.
- `tests/motion` es la suite rápida. `tests/ui` monta transformaciones y
  modales y se ejecuta solo al cerrar módulo o si el cambio toca esa suite.
- Un fallo intermitente no se reintenta hasta que pase: se corrige la espera
  (`tryVerify`/`tryCompare`) o se reporta como flaky.

### 5.2 Cierre de tarea

- Antes de cerrar cualquier tarea:
  1. Validar sintaxis de todos los `.json` (`inputconfig.json`, `iconsconfig.json`, `uiconfig.json`, `plugin.json`, `locales/*.json`).
  2. Ejecutar `scripts/qmllint.sh`: genera el árbol `qs.*` desde el repo y exige `0` warnings. No se acepta “warnings externos” como excusa.
  3. Ejecutar `scripts/run-tests.sh fast` (o `full` si el cambio toca `tests/ui`) una sola vez.
- Mantener `docs/ROADMAP.md` y `docs/ARCHITECTURE.md` actualizados cuando se complete o agregue un módulo.
- Al terminar cada modificación, realizar un commit convencional en git a nombre de `JoseV. <contact@jessvega.me>`.

---

## 6. Review findings and implementation contracts

- Read this file, `docs/SPECS.md`, `docs/ARCHITECTURE.md` and
  `docs/ROADMAP.md` before changing code. Inspect the working tree and preserve
  other agents' edits and untracked files. Keep commits limited to one purpose.
- Write new code, identifiers and necessary comments in English. Prefer clear
  names and short functions; comments explain constraints or intent rather
  than narrating the code. Avoid unrelated style rewrites during bug fixes.
- Screen composition may instantiate existing controls and modal components;
  reusable control visuals belong in primitives, widget composition in widgets,
  and backend operations in injected services. Widgets must not import screens.
  Primitive drawing with QtQuick shapes is valid; do not move it into screens.
- Reuse Theme/StyleTokens for shared visual values and MotionTokens for motion.
  Local geometry ratios and algorithmic tolerances may be named constants;
  they are not a reason to create a second theme/configuration system.
- Every action glyph must describe the actual dispatched action: audio target
  browsing uses `I.ActionOption.L/R`, mute uses `I.PressStick.R`. A mouse button
  must not advertise LB/RB or X when those buttons execute different actions.
- A public selection key, its displayed carousel index and its action target
  must stay synchronized after external selection, model updates and removal.
  Use guarded updates with one selection authority; test their agreement.
- Bound option lists to the available panel viewport. Provide scrolling and
  reveal the focused row when content exceeds it. Clamping only the outer
  surface height does not constrain its children. Test long workspace lists.
- Measure transform content at a stable destination width independent of the
  animated surface width. Never feed animated child implicit size back into
  the geometry driving that same animation. Coalesce geometry notifications
  where needed and avoid identical writes or reentrant updates. `Qt.callLater`
  alone does not prove convergence or fix a cyclic dependency.
- Preserve the approved controls: Home's window shortcuts are intentional;
  the expanded player's D-pad options are only available Lyrics/Repeat/Shuffle.
  Y opens its player selector. Its volume icon remains reserved for a future
  right-stick knob. Do not broaden these exceptions to other screens.
- Test rapid reversal, model changes and focus return for transition changes.
  Passing offscreen tests does not prove live responsiveness or performance;
  report measured evidence separately from manual acceptance and hypotheses.
- Use `scripts/qmllint.sh` to resolve the real `qs.*` modules from the repo.
  Fix local unused imports and fixture warnings; do not claim zero diagnostics
  when they remain. Report sandbox restrictions separately from test failures.
- Keep documentation internally consistent, including configured deadzones and
  completed versus pending modules. Hardware checks must state what was tested;
  synthetic tests do not establish physical hotplug acceptance.

## 7. Overlay lifecycle, performance and theme contracts

These contracts come from the measured performance review and must be kept:

- Keep only the **current screen** loaded across overlay close; unload the rest.
  Inject `screenActive` and pause hidden reactive work (window carousel, lyric
  subscription, marquee, audio snapshots).
- Keep the overlay Wayland surface **mapped** while closed: content visible only
  when `active`, empty input mask when inactive, keyboard focus gated. `screen`
  follows `CompositorService.getFocusedScreen()` and locks while open.
- Do not animate full-screen group opacity or scale. The entrance slides only
  `SlideManager` content; `TopBar`/`FooterBar` stay static. Respect clipping and
  `MotionTokens`.
- Hidden modals must be owner-gated (`ownerActive`); never let a cached screen
  run Cava or another service behind the active one.
- `AudioControlService` builds snapshots only when `live`; long option lists use
  `ListView`/virtualization instead of an unbounded `Repeater`.
- One selection authority for public key, visual index and action target.
  External selection must sync all three with guarded updates; cover model
  updates and removal.
- Theme contrast uses Material 3 semantic pairs: `onSurface` for primary,
  `onSurfaceVariant` for muted, `primary`/`onPrimary` for accent-filled controls,
  `secondaryContainer`/`onSecondaryContainer` for the profile chip and
  `outlineVariant` for borders/tracks. Never put `accentColor` text on an
  `accentColor` fill; do not hardcode white on accent. Verify dark and light.
- Primitive imports stay within `qs.Common`/`qs.Widgets`; UI-only icons
  (`DCommon`) are composed in widgets, not in `components/primitives/`.
- Input holds/repeats bind to `source + code`, not to the current mapping; a
  config reload cancels pending gestures. Keyboard normalization covers A-Z,
  0-9 and F1-F12.
- `LyricsAdapter` is the only owner of `LyricsSubscription`; widgets consume the
  adapter instead of `LyricsService.controller`.
- `DconsoleBridge` is the only QML client of the `dconsole` socket. Services use
  `sendCommand(action, params, callback)` and `event(topic, data)`; they never
  open their own socket. `InputManager` translates normalized input into `I.*`
  and never executes system shortcuts, which belong to `dconsole`.
- Compositor window and workspace identifiers are strings (`"0x1234"`, `"3"`).
  Use `""` as the empty sentinel; never compare them with `< 0` or `-1`.
- Files not wired into `ConsoleDaemon` or a registered screen are classified in
  `docs/ARCHITECTURE.md` as prototypes/future work; do not silently treat them
  as current flow.
