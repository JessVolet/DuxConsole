# DuxConsole — Especificaciones Técnicas

## Anchored container transform

The expanded media player uses `I.Options` to open a player selector through
`TransformSurface`. Selection is keyed by MPRIS `dbusName`; pinned players do
not silently fall back on disconnection. Pin state lasts for the plugin session.
Lyrics use a rectangular contained panel inside the slanted player, keeping
the text upright and avoiding a mismatch between panel and content shear.

Reusable transition contract: [CONTAINER_TRANSFORM.md](CONTAINER_TRANSFORM.md).
Global configuration controls direction, size, shape, radius, padding, anchor,
duration and curve. Geometry is isolated in `core/motion`; UI is composed by
`TransformSurface`. Existing surfaces are compatible by default; new contained
surfaces reserve their full shear displacement inside the declared bounds.

## 1. Visión y Arquitectura General (2 piezas desacopladas)

### Frontend (`DuxConsole` — Plugin Quickshell / DMS)
- Responsabilidad exclusiva: interfaz gráfica, navegación por foco, animaciones, internacionalización y glifos.
- Consume servicios nativos de DMS (`qs.Services`: `AudioService`, `BrightnessService`, `BluetoothService`, `NightModeService`, `PowerProfileWatcher`, `MprisController`).
- Se comunica con el backend `dconsole` mediante un único cliente **Unix Socket** (`services/DconsoleBridge.qml`), protocolo v1 con `id` y eventos por `topic`; el compositor, el mando, las sesiones, la biblioteca y las capturas vienen de ahí.

### Backend (`dconsole` — Binario único en Go: CLI + daemon `systemd --user`)
- **Orquestador de InputPlumber** por D-Bus (`org.shadowblip.InputPlumber`):
  - Cambio de perfiles (`desktop`, `xbox`, `xbox360`, `ds4`, `generic`).
  - Detección de giroscopio opcional (`null` si el dispositivo no es compatible).
  - Remapeo tipo Steam Input y captura global del botón `Guide`.
- **Fail-safe de mando**: si el Unix Socket con Quickshell se desconecta o el overlay falla, el daemon libera InputPlumber automáticamente a modo `gamepad` en milisegundos.
- **Ecosistema Gaming y Servicios**:
  - Lectura de manifiestos de Steam (`.vdf` / `.acf`) y caché local de SteamDB / ProtonDB.
  - Logros (Steam + RetroAchievements).
  - Discord IPC, `gpu-screen-recorder` (replay 30s) y KDE Connect.
- **CLI**: subcomandos `dconsole daemon`, `dconsole profile <name>`, `dconsole input release`, `dconsole status`, `dconsole sync`.

---

## 2. Contratos de Configuración Data-Driven

Todos los archivos JSON se cargan con `Quickshell.Io.FileView` (`watchChanges: true`) para recarga en caliente:

| Archivo | Consumidor | Responsabilidad |
| :--- | :--- | :--- |
| `inputconfig.json` | `core/shell/InputManager.qml` | Mapeo `keyboard` y `gamepad` a acciones semánticas (`I.*`), `gestures` (`repeatInitialMs`, `repeatIntervalMs`, `repeatable`, `holds`, `chords`). |
| `iconsconfig.json` | `core/shell/IconsPadManager.qml` | Mapeo por dispositivo (`keyboard`, `xbox`, `playstation`, `switch`, `steamdeck`) con variantes `mono` (`filled`/`outline`) y `colored` (`filled`/`outline`) apuntando a `assets/InputIcons/`. |
| `uiconfig.json` | `core/shell/I18n.qml` / `StyleTokens.qml` / `MotionTokens.qml` | Idioma (`language`), animaciones (`animations.enabled`, `animations.speed`, `animations.fadeInMs`, `animations.fadeOutMs`), tema (`theme.*`, incluyendo `theme.cardOpacity`) y glifos (`icons.colorMode`: `"dms"` \| `"colored"` \| `"custom"`, con migración `"native"` → `"colored"`; `icons.style`: `"filled"` \| `"outline"`; `icons.customColor`; `icons.showBackdrop`: `bool`). |
| `locales/<lang>.json` | `core/shell/I18n.qml` | Diccionarios por idioma (`es.json`, `en.json`, ...) resueltos mediante `t(key, fallback)`. |

---

## 3. Contrato de Capas y Navegación (`LayerManager` + `NavigationManager` + `FocusZone`)

- **Separación estricta de 3 niveles ControlFriendly**:
  - **Macro-navegación (`I.Dpad.*`)**: navega exclusivamente entre `FocusZone`s de la capa activa (cono direccional o overrides `navUp`/`navDown`/`navLeft`/`navRight`). No altera `currentSubIndex`.
  - **Micro-navegación (`I.ActionOption.L/R` — LT/RT o `1`/`3`)**: cicla sub-ítems dentro de la `FocusZone` activa solo cuando `subItemCount > 0`, manteniendo el foco global y con wrap-around circular.
  - **Slides (`I.ActionSlide.L/R` — LB/RB o `Q`/`E`)**: cambia de pantalla en `SlideManager` únicamente cuando `layerManager.topLayer === "dashboard"`.
- **Pila de capas**: `dashboard` → `wheel` → `modal` (`LayerManager.topLayer` / `activeLayer`).
- **Autoridad única (`NavigationManager`)**: centraliza registro de zonas, `ensureFocus(layerName)`, `move(direction)`, validación de capacidades y `activeHints`. `FocusZone` encapsula capacidades (`defaultFocus`, `expandable`, `subItemCount`, `actionHints`) y `LayerManager` administra la pila y `focusMemory`.
- **Memoria de foco y prioridad**: al empujar (`push(layer)`) una capa nueva, `LayerManager` guarda la `FocusZone` activa en `focusMemory`. Al restaurar o entrar a una capa, `NavigationManager.ensureFocus()` prioriza: 1) foco recordado válido en `focusMemory`, 2) zona con `defaultFocus: true`, 3) fallback espacial arriba-izquierda.
- **Indicador de foco**: `FocusZone.showFocusRing` permite que widgets con componentes enfocables propios oculten el anillo de zona y trasladen el estado visual al borde del elemento seleccionado.
- **Regla `inert`**: toda `FocusZone` cuyo `layerName !== layerManager.topLayer` queda bloqueada (`inert: true`), ignorando D-Pad, `LT`/`RT`, activación y expansión.
- **Enrutamiento global en `ConsoleOverlay.qml`**:
  - `I.Refuse` ejecuta `layerManager.pop()`; solo cierra el overlay si `topLayer` ya es `"dashboard"`.
  - `I.ActionSlide.L` y `I.ActionSlide.R` quedan bloqueados cuando `topLayer !== "dashboard"`.
  - `I.Select` se despacha desde `NavigationManager.handleAction()` hacia `FocusZone.requestExpand()` solo si `expandable === true`.
  - `I.Options` se despacha desde `NavigationManager.handleAction()` hacia `FocusZone.triggerOptions()` (`optionsTriggered`) para abrir el menú contextual de la ventana seleccionada.

---

## 4. Contrato del Adaptador `WindowManager` (`services/WindowManager.qml`)

- **Protocolo**: `dconsole` (`compositor.state`, `compositor.windows_changed`, `compositor.workspaces_changed`, `compositor.outputs_changed`). Sin sockets propios ni acceso directo a Niri/Hyprland; reconexión y estado `unavailable` los reporta el bridge.
- **Modelo normalizado**: `windows` (`{ id, pid, title, appId, appName, workspaceId, workspaceIndex, workspaceName, output, isFocused, isFloating, isFullscreen, isActiveGame, gameId, region }`), `workspaces` (`{ id, index, name, output, isActive, isFocused }`), `outputs` (`{ name, make, model, logicalWidth, logicalHeight, x, y, scale }`). `id` y `workspaceId` son `string`.
- **Acciones por ID explícito**: `focusWindow(id)`, `moveWindowToMonitor(id, output)`, `moveWindowToWorkspace(id, wsId)`, `toggleFullscreen(id)`, `closeWindow(id)`; se traducen a `window.focus`, `window.move_to_monitor`, `window.move_to_workspace`, `window.toggle_fullscreen` y `window.close`.
- **Terminación de procesos**: no se ejecuta desde DuxConsole. `window.close` solo solicita el cierre al compositor.
- **Backend `noop`**: deja el servicio `unavailable` y las listas vacías; la UI muestra el estado vacío, nunca datos de otro backend.

---

## 5. Contrato Visual y Primitivas

- **Composición del Overlay y Política de Superficies (`Bg.qml` + `StyleTokens.qml`)**:
  - `Bg.qml` es el **único** componente con transparencia global (`StyleTokens.scrimColor()`, configurable vía `theme.scrimOpacity`, default `0.58`) para mantener visible el juego/escritorio detrás.
  - Las superficies de contenido (`SlantedSurface` con role `card`) admiten transparencia intencional controlada por `theme.cardOpacity` y `surfaceOpacity`; las superficies de chrome siguen opacas. Los estados `disabled` usan `StyleTokens.disabledSurfaceColor()` y `disabledOnSurfaceColor()` en lugar de reducir `opacity`. Sigue los roles Material 3 del host; `themeMode` se retiró por no tener efecto. `Bg.qml` mantiene el scrim global configurable; los modales no añaden un segundo scrim.
- **Chrome persistente (`TopBar.qml` + `FooterBar.qml`)**: Instanciado una sola vez en `ConsoleOverlay.qml` fuera de los loaders de `SlideManager.qml`, por lo que permanece montado al cambiar entre slides. `SlideManager` mantiene una pantalla cargada por slide mientras el overlay está abierto y solo conserva la pantalla actual al cerrar, inyectando `screenActive` para pausar el trabajo reactivo de las pantallas cacheadas pero ocultas; se ancla entre `topBar.bottom` y `footerBar.top`.
- **Surface y pantalla**: La surface del `PanelWindow` permanece mapeada entre aperturas (contenido oculto y `mask` vacía al cerrar) para evitar el coste de remapeo; la entrada anima solo la pantalla. `screen` sigue al monitor enfocado mediante `CompositorService.getFocusedScreen()` y se fija mientras el overlay está abierto.
  - `TopBar`: 3 cápsulas sólidas/opacas independientes sobre un `Item` transparente (sin barra continua compartida): **Brand** izquierda (badge de 76 px con logo de 56 px pegado al borde izquierdo del pill de 44 px, `CircularProgressGlyph` Guide + `DUXSHELL`/`CONSOLE`; SVG original tintado morado claro en oscuro y morado profundo en claro), **Navigation** centrada (`LB`/`RB` fuera de la cápsula + píldora de acento para el slide activo de `ScreenRegistry`), **Status** derecha (batería mando `--` si desconectado + `UPower` + `SystemClock` con formato/precisión de DMS + avatar circular de 76 px de `PortalService` en el anillo Start, sobresaliendo de un pill de 44 px).
  - `FooterBar` + `ActionHints`: tarjetas individuales en `Flow` (`Qt.RightToLeft`) ancladas abajo a la derecha consumiendo `NavigationManager.activeHints`. Como `wlr-layer-shell` en Quickshell no expone blur por tarjeta individual, cada tarjeta usa una superficie sólida/opaca de alto contraste como fallback legible sin `MultiEffect` falso.
- **`SlantedSurface.qml`**: `role` (`"card"` | `"chrome"`), `skewAngle`, `focused`, `selected`, `disabled`, `radius`, `borderWidth`, `motionTokens`. Aplica `Matrix4x4` shear solo a `bgShape`; `content` permanece recto y sin deformación de hit-testing.
- **`SlantedImage.qml`**: recorta una `Image` recta (sin shear) usando `MultiEffect` (`maskEnabled: true`) contra la máscara inclinada y redondeada de `SlantedSurface`; soporta `fillMode`, estados `Loading`/fallback, gradiente inferior y `overlayContent`. Limitación conocida: requiere `layer.enabled: true` en el contenedor enmascarado.

---

## 6. Mapa de Directorios

```text
DuxConsole/
├── AGENTS.md                        # Reglas operativas estrictas para agentes y devs
├── CREDITS.md                       # Créditos y licencias (Kenney Input Prompts CC0)
├── ConsoleDaemon.qml                # PluginComponent DMS + IpcHandler ("duxConsole")
├── inputconfig.json                 # Config editable de entrada y gestos
├── iconsconfig.json                 # Config editable de glifos por dispositivo
├── uiconfig.json                    # Config editable de UI e idioma
├── plugin.json                      # Manifiesto del plugin DMS
├── assets/
│   └── InputIcons/                  # Kenney Input Prompts (SVGs Xbox, PS, Keyboard, etc.)
├── components/
│   ├── chrome/                      # Marco persistente (Bg.qml, FocusRing.qml, ...)
│   ├── primitives/                  # Átomos UI (buttons/, sliders/, glyphs/, text/)
│   └── widgets/                     # Bloques compuestos reutilizables
├── core/
│   ├── shell/                       # ConsoleOverlay, InputManager, IconsPadManager, I18n, ScreenBase, ScreenRegistry, SlideManager
│   ├── interaction/                 # LayerManager, FocusZone
│   └── motion/                      # Tokens y transiciones configurables
├── locales/                         # Traducciones (es.json, en.json)
├── screens/
│   ├── slides/                      # Vistas principales (capa "dashboard")
│   ├── overlays/                    # Ruedas orbitales (capa "wheel")
│   └── modals/                      # Modales y diálogos (capa "modal")
├── services/                        # DconsoleBridge y wrappers de qs.Services
└── docs/
    ├── ARCHITECTURE.md
    ├── SPECS.md
    └── ROADMAP.md
```
