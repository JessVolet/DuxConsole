# DuxConsole — Arquitectura por Archivo (Problema → Solución)

### Audio controls

- `services/AudioControlService.qml` normalizes DMS audio and applies volume,
  mute, device activation and supported output options by current stable key.
- `services/AudioDevicePreferences.qml` persists independent multiple input and
  output pins through injected DMS plugin state.
- `components/widgets/audio/` contains the CarouselView-based AppVolumeMixer
  with AudioAppTile cards, plus independent AudioOutputSelector and
  AudioInputSelector over the shared AudioTargetList/AudioListItem Material 3
  list presentation with adaptive visible rows. AudioPanel provides the tonal
  section surface and AudioDeviceOptions owns reusable option content and
  anchored presentation. AudioControls composes them with a knob and Home's
  shared MediaPlayerCard on the top-right rail.
- `components/primitives/controls/VolumeKnob.qml` is a backend-free controlled
  primitive; `core/interaction/AngularKnobController.qml` and AngularKnobMath
  implement absolute 270-degree mapping, deadzone, hysteresis and rearming.
- `screens/slides/AudioScreen.qml` assembles widgets only. ConsoleOverlay
  injects DMS AudioService and plugin state through the existing slide boundary.
- Full contracts and remaining hardware dependency: [AUDIO_WIDGETS.md](AUDIO_WIDGETS.md).

### Anchored transform modules

- `core/motion/ContainerGeometry.js`: pure placement and viewport constraints.
- `core/motion/ContainerTransform.qml`: source snapshot, reversible progress,
  exact origin anchor and configurable destination; no UI dependencies.
- `components/primitives/surfaces/TransformSurface.qml`: contained inclined,
  rounded or rectangular surface with optional stationary origin delegate.
- `SlantedSurface.contained`: opt-in bounded shape and safe content margins;
  legacy callers keep their geometry. Empty backdrops no longer enable a mask
  layer unnecessarily.
- Contract, composition and audit: [CONTAINER_TRANSFORM.md](CONTAINER_TRANSFORM.md).

Este documento detalla qué problema resuelve cada archivo de `DuxConsole/`, cómo lo soluciona, qué dibuja (si es visual) y cómo se mantienen desacopladas las dependencias.

---

## 1. Dirección de Dependencias

```mermaid
flowchart TD
    S["screens/ (slides, modals, overlays)"] --> C["components/ (chrome, widgets, primitives)"]
    S --> CS["core/shell/ + core/interaction/ + core/motion/"]
    S --> SV["services/"]
    CW["components/widgets/"] --> CP["components/primitives/"]
    CW --> CI["core/interaction/ + core/motion/"]
    CP --> CM["core/motion/ + qs.Common + qs.Widgets"]
    CO["core/shell/ConsoleOverlay.qml (Composition Root)"] -. "Excepción única" .-> CC["components/chrome/ + services/"]
```

- **Regla estricta**: `core/` nunca importa `components/`, `screens/` ni `services/`, con la única excepción del *Composition Root* en `core/shell/ConsoleOverlay.qml`.

---

## 2. Raíz del Plugin y Configuración Data-Driven

### `plugin.json`
- **Problema**: DMS necesita descubrir el tipo de plugin, su punto de entrada y versión mínima compatible sin ejecutar QML.
- **Solución**: Declara `id: "duxConsole"`, `type: "daemon"` y `component: "./ConsoleDaemon.qml"`.

### `ConsoleDaemon.qml`
- **Problema**: El overlay debe permanecer disponible en segundo plano y abrirse/cerrarse mediante atajos de teclado o comandos externos.
- **Solución**: Instancia `PluginComponent`, expone un `IpcHandler` (`target: "duxConsole"`) con `toggle()`, `open()`, `close()` y `screen(id)` (abre el overlay en una pantalla concreta, incluidas las ocultas del menú), y monta `ConsoleOverlay` enlazado a `overlayOpen` y `requestedScreen`. No dibuja UI propia.

### `inputconfig.json`
- **Problema**: Hardcodear teclas o códigos de mando (`BTN_SOUTH`, `Return`) rompe la portabilidad entre teclado, Xbox, PlayStation y distintos usuarios.
- **Solución**: Mapea códigos crudos de `keyboard` y `gamepad` a acciones semánticas (`I.*`) y define `gestures` (`repeatInitialMs`, `repeatIntervalMs`, `repeatable`, `holds`, `chords`).

### `iconsconfig.json`
- **Problema**: Cada mando tiene iconos y variantes distintas (`filled`/`outline`, `mono`/`colored`) y las rutas no deben vivir dentro del código QML.
- **Solución**: Mapea códigos crudos por dispositivo (`keyboard`, `xbox`, `playstation`, `switch`, `steamdeck`) hacia sus SVGs en `assets/InputIcons/` con variantes `mono` y `colored` opcional.

### `uiconfig.json`
- **Problema**: Ajustar idioma, animaciones, opacidad o modo visual sin recompilar ni editar QML.
- **Solución**: Centraliza `language`, `animations` (`enabled`, `speed`, `fadeInMs`, `fadeOutMs`), `theme` (`accentSource`, `customAccent`, `skewAngle`, `blurEnabled`, `scrimOpacity`, `cardOpacity`, `scale`) e `icons` (`colorMode`, `style`, `customColor`, `showBackdrop`). Las superficies de componentes son sólidas; solo `Bg.qml` controla transparencia global. `blurEnabled` gobierna los fondos difuminados del reproductor.

### `locales/es.json` y `locales/en.json`
- **Problema**: Textos literales en QML impiden cambiar de idioma en caliente.
- **Solución**: Diccionarios JSON organizados por sección (`nav.*`, `demo.*`, `hints.*`, `error.*`). Para agregar un idioma basta crear `locales/<code>.json` y ajustar `"language"` en `uiconfig.json`.

---

## 3. `core/shell/` — Infraestructura del Overlay

### `core/shell/ConsoleOverlay.qml`
- **Problema**: Se necesita una ventana Wayland fullscreen que capture teclado de forma exclusiva al abrirse, coordine entrada, capas, foco, estilos y reporte errores si una pantalla falla.
- **Solución**: Actúa como *Composition Root* (`PanelWindow` en `WlrLayer.Overlay`). Instancia `ScreenRegistry`, `LayerManager`, `NavigationManager`, `I18n`, `StyleTokens`, `MotionTokens`, `IconsPadManager`, `DconsoleBridge`, `ControllerService`, `WindowManager`, `WindowIconProvider` e `InputManager`. Inyecta los servicios de ventana a través de `SlideManager`; en `onActiveChanged` asegura foco al abrir (`ensureFocus`) y limpia estado al cerrar (`resetState`, `reset`). La surface Wayland permanece mapeada mientras el overlay está cerrado (contenido oculto y `mask` de input vacía) para no pagar su creación en cada apertura. Al abrir, solo la pantalla actual entra con un slide horizontal de `sheetEntranceDuration` (300 ms por defecto); `TopBar` y `FooterBar` quedan estáticos. `screen` sigue al monitor enfocado vía `CompositorService.getFocusedScreen()` y se fija mientras el overlay está abierto. `I.Guide` (tap) e `I.Guide.Hold` (mantener) cierran el overlay. `requestedScreen` permite abrir una pantalla concreta desde IPC. El daemon suprime su toggle mientras el cliente está capturado.
- **Qué dibuja**: Monta `Bg`, el contenido de `SlideManager`, `FocusRing` y `ErrorBanner`.

### `core/shell/InputManager.qml`
- **Problema**: Los eventos llegan desde fuentes distintas (teclado Qt y `controller.input` de `dconsole`) y requieren repetición controlada, holds (`I.Guide`) y acordes (`I.Guide + ...`).
- **Solución**: Traductor de semántica de UI, no dueño del hardware. Carga `../../inputconfig.json` con `FileView` (`watchChanges: true`), normaliza pulsaciones/liberaciones en `handleRawPress`/`handleRawRelease`, actualiza `activeDevice` (incluido el dispositivo activo que reporta `ControllerService`) y emite la señal única `triggered(action, payload)`. Los shortcuts de sistema los ejecuta `dconsole` y no se re-emiten aquí. Cada pulsación se recuerda por `source + code` para liberar exactamente la acción que empezó, incluso si la config cambia; recargar cancela holds/repeats pendientes. El adaptador de teclado cubre A-Z, 0-9 y F1-F12, y avisa de nombres no soportados.

### `core/shell/IconsPadManager.qml`
- **Problema**: La UI pide glifos por acción semántica (`"I.Accept"`), no por tecla o botón físico, y debe adaptarse al dispositivo activo y modo de color.
- **Solución**: Lee `../../iconsconfig.json` con `FileView`, cruza `inputManager.config` con `StyleTokens` (`dms`/`colored`/`custom`, `filled`/`outline`, migración `"native"` → `"colored"`) y expone `resolve(action)`, `resolveMediaIcon(name)`, `resolveUiName(name)` y `resolveUiIcon(name)` para iconos de interfaz declarados en la sección `ui`.

### `core/shell/I18n.qml`
- **Problema**: Las pantallas necesitan textos traducidos con recarga en caliente al editar `uiconfig.json` o `locales/*.json`.
- **Solución**: Lee `language` de `uiconfig.json` (soporta `"auto"`), carga `locales/<lang>.json` con `FileView` (`watchChanges: true`) y expone `t(key, fallback)`.

### `core/shell/StyleTokens.qml`
- **Problema**: Los componentes necesitan roles semánticos consistentes con el tema de DMS sin duplicar una paleta propia.
- **Solución**: Carga `uiconfig.json`, resuelve `accentColor` (Matugen o `customAccent`), `scrimColor(mult)`, `surfaceColor(role)`, `onSurfaceColor(role)` y `borderColor(role)` para `"chrome"` y `"card"`. Las superficies siguen los roles Material 3 del host; `themeMode` y `_isLightRole` se retiraron por no tener efecto real.

### `core/shell/ScreenRegistry.qml`
- **Problema**: `SlideManager` y `TopBar` necesitan conocer las pantallas disponibles sin acoplar rutas ni títulos hardcodeados.
- **Solución**: Expone el arreglo `screens` con `{ id, labelKey, icon, source, aliases?, hidden? }` apuntando a `../../screens/slides/...`, y `visibleScreens` (sin las ocultas) para `TopBar`. Las entradas con `hidden: true` no entran en el ciclo LB/RB ni en las pestañas, pero siguen disponibles por `screen(id)`; `aliases` acepta nombres estables como `sound`, `capturas`, `logros` o `configuracion`. Las pantallas visibles actuales son Inicio, Sonido, Capturas, Logros y Configuración.

### `core/shell/SlideManager.qml`
- **Problema**: Cargar slides dinámicamente, inyectarles los gestores compartidos, capturar fallos de carga QML y evitar que cada cambio de escena reconstruya la pantalla completa.
- **Solución**: Un `Repeater` mantiene un `Loader` por entrada de `ScreenRegistry.screens`; solo el `currentIndex` es visible y las pantallas ya visitadas siguen cargadas mientras el overlay está abierto, así volver a una escena no reconstruye su árbol QML. Al cerrar el overlay solo la pantalla actual permanece cargada (inactiva, con `screenActive: false`) y las demás se descargan, de modo que reabrir no reconstruye el slide pero no quedan animaciones de pantallas ocultas. Inyecta `inputManager`, `layerManager`, `navigationManager`, `iconsPadManager`, `i18n`, `styleTokens`, `motionTokens`, `windowManager`, `windowIconProvider`, `mediaService`, `audioService`, `registry` y `currentSlideIndex`; un `Binding` expone además `screenActive` para que las pantallas cacheadas pero ocultas pausen trabajo reactivo (`WindowCarousel`, `MediaPlayerCard`). `next`/`prev` saltan entradas `hidden`; `select(id)` las acepta y devuelve si encontró la pantalla. Al cambiar de slide, la pantalla entrante se desplaza desde el lado de la dirección (±6% del ancho, `durationMorph` + `easingSnappy`) dentro de un contenedor recortado, y llama `ensureFocus` porque la pantalla anterior sigue registrada pero oculta. Al abrir el overlay, un token de entrada reutiliza el mismo desplazamiento sobre la pantalla actual con `sheetEntranceDuration`, dejando el chrome intacto. Si `status === Loader.Error`, captura `errorString()` vía `Qt.createComponent()` para `ErrorBanner` (solo de la pantalla actual).

### `core/shell/ScreenBase.qml`
- **Problema**: Evitar que cada slide repita márgenes, propiedades de servicios inyectados y helpers de traducción; además, las alturas fijas de los widgets no deben amontonarse en salidas pequeñas.
- **Solución**: `Item` base (`anchors.fill: parent`) con un contenedor de diseño de 1600×860 escalado de forma uniforme: `contentScale = min(1, ancho/1600, alto/860) * theme.scale` (límites 0.5–1.25, origen superior izquierdo). Los hijos se componen a la resolución de diseño y se reducen juntos (geometría, fuentes y espaciados), así 720p encaja en vez de desbordar. Las propiedades inyectadas y `tr()` se mantienen; el chrome del overlay queda fuera de esta escala.

---

## 4. `core/interaction/` — Capas, Foco y Navegación

### `core/interaction/LayerManager.qml`
- **Problema**: Al abrir un modal o wheel sobre el dashboard, el foco de la pantalla inferior no debe perderse ni responder a eventos.
- **Solución**: Mantiene la pila de capas (`stack`, `topLayer`), guarda el identificador de la `FocusZone` activa en `focusMemory` al hacer `push()` y expone `setActiveZone()`, `focusZone()` y `rememberedZoneRef()`. Rechaza zonas que `NavigationManager` considera no enfocables por visibilidad efectiva, no solo por su `visible` local.

### `core/interaction/NavigationManager.qml`
- **Problema**: Si múltiples gestores seleccionan foco en paralelo, se producen carreras entre `defaultFocus` y el orden de registro; además las pantallas no deberían cablear manualmente cada `navUp`/`navDown` ni duplicar lógica de hints.
- **Solución**: Es la **autoridad única** de registro (`registerZone`/`unregisterZone`), selección inicial (`ensureFocus`: memoria → `defaultFocus` → arriba-izquierda), navegación espacial por cono direccional e `_intervalGap` (`move`), validación de capacidades (`subItemCount > 0` para LT/RT, `expandable` para `I.Select`) y cálculo de `activeHints`. `isFocusable()` recorre la cadena de ancestros: una zona de una pantalla cacheada pero oculta no puede recibir foco.

### `core/interaction/FocusZone.qml`
- **Problema**: Las secciones interactivas necesitan declarar sus capacidades y bloquearse automáticamente cuando están debajo de un modal.
- **Solución**: `Item` que envuelve una región navegable, calcula `inert` (`!layerManager.isLayerActive(layerName)`), guarda `currentSubIndex` para `LT`/`RT`, declara `defaultFocus`, `expandable`, `showFocusRing`, `actionHints` y emite `activated`, `secondaryTriggered`, `expandRequested` y `subItemCycled`.

---

## 5. `core/motion/` y `services/`

### `core/motion/MotionTokens.qml`
- **Problema**: Duraciones hardcodeadas impiden desactivar animaciones o ajustar su velocidad globalmente.
- **Solución**: Lee `uiconfig.json` con `FileView` y expone `durationFast`, `durationNormal`, `durationMorph`, `fadeInDuration`, `fadeOutDuration` (en `0` si `animations.enabled === false`) y curvas estándar. Las duraciones base (`durationFastMs`, `durationNormalMs`, `durationMorphMs`) y las curvas (`easingSnappy`, `easingSmooth`, `easingSpring`, `fadeInEasing`, `fadeOutEasing`) se pueden sobrescribir desde `animations`.

### `core/media/LyricsMatch.js`
- **Problema**: `MediaPlayerCard` y `MediaPlayerExpanded` repetían la validación de letras y `MediaService.matchesTrack()` aceptaba títulos sin metadatos.
- **Solución**: Funciones puras `trackMatches()` y `hasValidLyrics()`; exigen título y comparan artista, álbum y duración cuando ambos lados los tienen. Los widgets de reproductor comparten la misma decisión.

### `services/LyricsAdapter.qml`
- **Problema**: Cada widget abría `LyricsService.controller` por su cuenta y solo la tarjeta creaba la suscripción, así que el estado dependía de quién estuviera montado.
- **Solución**: Un único adaptador inyectado desde `ConsoleOverlay` a través de `SlideManager`. Mantiene la `LyricsSubscription`, expone `hasLyrics`, líneas, índice y línea actual; `MediaPlayerCard`, `MediaPlayerExpanded` y `MediaLyricsPanel` solo consumen el adaptador.

### `services/DconsoleBridge.qml`
- **Problema**: Quickshell necesita hablar con el daemon Go `dconsole` (comandos, respuestas y eventos push) sin abrir un socket por servicio, y seguir funcionando con daemons legacy.
- **Solución**: Único cliente `Quickshell.Io.Socket` de `$XDG_RUNTIME_DIR/dconsole.sock`, con reconexión cada `2000 ms` y `SplitParser` NDJSON. Envía envolturas v1 (`{v:1,id,type:"command",action,...}`) por `sendCommand(action, params, callback)`, correlaciona `response` por `id` con watchdog de timeout y republica `event(topic, data)`. Acepta `button`/`axis`/`status` y `ack` legacy y los normaliza como eventos. Envía el estado del overlay como `{v:1,id,type:"overlay",active}` (compatible con legacy). Enruta `controller.input` a `InputManager` por `inputconfig.analog` y reinicia el input ante `connected:false`/`grabbed:false`, de modo que soltar, desconectar o fallar la captura exige una posición neutra antes de rearmar.

### `services/ControllerService.qml`
- **Problema**: La UI necesita estado del mando (dispositivo activo, perfil, dispositivos, batería) y comandos de hardware (perfiles, remap, shortcuts, rumble, LED, power-off, autosleep) sin duplicar el protocolo en cada pantalla.
- **Solución**: Espeja `controller.status` y `controller.telemetry` del bridge en propiedades tipadas (`active`, `device`, `profile`, `devices`, `batteryCapacity`, `hasBattery`) y expone métodos que envían los comandos v1. Se limpia al desconectarse el daemon; el TopBar consume la batería y el `InputManager` el dispositivo activo.

### `services/WindowManager.qml`
- **Problema**: Las pantallas y widgets necesitan enumerar ventanas, workspaces y monitores y ejecutar acciones sobre una ventana por ID sin acoplar sockets ni comandos IPC en el QML visual.
- **Solución**: Adaptador de solo lectura sobre `dconsole`: pide `compositor.state` y se actualiza con `compositor.windows_changed`, `compositor.workspaces_changed` y `compositor.outputs_changed`; normaliza IDs a `string` y expone `isActiveGame`/`gameId`. Las acciones se delegan como `window.focus`, `window.move_to_monitor`, `window.move_to_workspace`, `window.toggle_fullscreen` y `window.close`. No habla con Niri/Hyprland, no expone PID y no termina procesos. Un backend `noop` deja el servicio `unavailable`.

### `services/WindowIconProvider.qml`
- **Problema**: Niri IPC y Quickshell Wayland no exponen capturas de píxeles por ID de ventana sin screencasting PipeWire permanente.
- **Solución**: Servicio visual que resuelve iconos XDG vía `Quickshell.iconPath(appId, true)` con fallback localizado. Lo instancia `ConsoleOverlay.qml` y lo inyecta a través de `SlideManager` para no invertir dependencias desde `components/widgets/` hacia `services/`.

### `services/MediaService.qml` y `services/CavaService.qml`
- **Problema**: `MediaPlayerCard` y el reproductor expandido necesitan datos MPRIS reales, cambio entre reproductores, búsqueda por posición (`seek`) y espectro de audio sin mantener procesos pesados cuando el modal está cerrado.
- **Solución**: `MediaService.qml` envuelve `Quickshell.Services.Mpris` (`Mpris.players.values`), expone metadatos, capacidades (`canSeek`, `shuffleSupported`, `loopSupported`, `volumeSupported`), `matchesTrack()` para validar letras contra la pista actual y acciones de transporte. `CavaService.qml` ejecuta `/usr/bin/cava` en modo `raw` únicamente mientras `MediaPlayerModal` está abierto y en reproducción.

### `components/primitives/surfaces/SlantedGeometry.js`, `components/primitives/meters/MediaProgressBar.qml` y `components/widgets/MediaLyricsPanel.qml`
- **Problema**: Las superficies inclinadas necesitan márgenes seguros y máscaras consistentes sin duplicar cálculos de `shear` ni recortar bordes o letras.
- **Solución**: `SlantedGeometry.js` centraliza `horizontalShearOffset`, `safeHorizontalInset` y `effectiveSkewAngle`. `MediaProgressBar` encapsula la pista, relleno, thumb y tiempos inclinados. `MediaLyricsPanel` presenta líneas nativas de `LyricsService.controller` en una superficie rectangular contenida, con texto recto, seguimiento sincronizado y desplazamiento manual de letras no sincronizadas; no requiere máscaras shader ni shear del texto.

### Media player selection and pinning

The expanded player centers equal-width transport and secondary action rows.
The Y player selector lives beside the source label; volume is an icon-only
control at the safe bottom-right edge, with a localized accessible percentage.

- `services/MediaPlayerSelection.qml` owns automatic/manual/pinned selection by
  MPRIS `dbusName`, not the display identity. `MediaService` supplies live players
  and delegates selection to this policy.
- `components/widgets/MediaPlayerPicker.qml` composes `TransformSurface`, a
  modal FocusZone and `MediaPlayerChoice` rows. Y (`I.Options`) opens from the
  player option in `MediaPlayerExpanded`; A selects, X toggles pinning and B pops
  back to the expanded player with its exact FocusZone restored.
- `MediaPlayerModal` keeps the expanded player mounted under the selector but
  disables its pointer controls. Picker details become interactive only after
  the container transformation completes. The source chip is hidden until the
  return animation finishes.
- Manual selection holds while that player exists. Automatic prefers a playing
  player. Pinning additionally retains the key when the player disappears:
  no other player is substituted until the same key reconnects, another is
  selected, or Automatic clears the pin. Pins are session state, not disk state.

### `components/widgets/CarouselActionAnchor.qml`, `WindowActionsPanel.qml` y `screens/modals/WindowOptionsModal.qml`
- **Problema**: Las opciones de ventana usaban un diálogo centrado desconectado de la tarjeta seleccionada en `WindowCarousel`.
- **Solución**: `CarouselActionAnchor` posiciona el botón `Y` siguiendo la geometría real de `WindowCarousel.selectedCardItem` vía `mapToItem`. Al abrir `WindowOptionsModal`, `TransformSurface` (`ContainerTransform`) transforma el propio botón `Y` en el menú `WindowActionsPanel` manteniendo su anclaje (`Y` → `B`), bloquea el ID de ventana objetivo al abrir y bloquea acciones mientras dura la transición.

### `components/widgets/MediaPlayerCard.qml`, `MediaPlayerExpanded.qml`, `screens/modals/MediaPlayerModal.qml` y `MediaPlayerPicker.qml`
- **Problema**: Mostrar un mini reproductor compacto con letras sincronizadas cuando existan (y carátula por defecto si faltan, cargan o no corresponden a la pista) y un reproductor expandido ControlFriendly con `LT`/`RT` visibles, transporte con SVG centralizados en `iconsconfig.json`, selector de reproductores y reserva para volumen por stick derecho.
- **Solución**: `MediaPlayerCard` muestra carátula, metadatos y marquee de letra sincronizada (usando `MotionTokens`); con `X` empuja la capa `"media-player"` (`MediaPlayerModal` + `MediaPlayerExpanded`), donde `Select` alterna entre `MediaLyricsPanel` y carátula cuando hay letras válidas, `LT`/`RT` buscan `±10s` si `canSeek`, `LB`/`RB` cambian pista, la cruceta D-Pad recorre únicamente `Letras`, `Repetir` y `Aleatorio` disponibles, `Y` abre `MediaPlayerPicker` desde `playerButton`, el icono de volumen queda reservado para una futura perilla con stick derecho y `B` cierra y restaura el foco.

### `components/widgets/WindowCarousel.qml`, `MediaPlayerCard.qml` y `screens/slides/HomeScreen.qml`
- **Problema**: Se requiere un prototipo inicial de `Inicio` separado del laboratorio `TestScreen.qml`.
- **Solución**: `HomeScreen.qml` presenta tarjetas independientes para título, descripción y monitor de la ventana seleccionada, un `WindowCarousel` centrado abajo en modo `iconOnly` y `MediaPlayerCard` abajo a la derecha. El carrusel mantiene modo rico para otras pantallas, `selectedWindowId` estable y micro-navegación LT/RT; la tarjeta seleccionada recibe borde de foco más ancho sin dibujar un `FocusRing` sobre toda la zona.

### `components/widgets/WindowInfoCard.qml` y `WindowInfoCards.qml`
- **Problema**: La ventana seleccionada necesita separar título, descripción de aplicación/workspace y monitor para facilitar su lectura rápida.
- **Solución**: `WindowInfoCards` compone tres `WindowInfoCard` reutilizables con contenido localizado y distribución vertical para dar ancho a la descripción; el título usa una jerarquía tipográfica mayor y las superficies usan transparencia configurada en `uiconfig.json`.

### `components/chrome/ModalPanel.qml` y `components/primitives/text/StatusMessage.qml`
- **Problema**: Los modales necesitan una superficie reutilizable y mensajes de error consistentes sin dibujar `StyledRect`/`StyledText` inline.
- **Solución**: `ModalPanel` encapsula una tarjeta sólida con `StyleTokens`; `StatusMessage` usa el color semántico de error del tema.

### `components/primitives/text/DisplayTitle.qml`
- **Problema**: Las pantallas necesitan títulos prominentes sin construir `StyledText` inline.
- **Solución**: Encapsula tipografía de encabezado y color semántico de superficie para ensamblaje desde screens.

---

## 6. `components/` y `screens/`

### `components/chrome/Bg.qml`
- **Problema**: Un fondo opaco tapa el juego/escritorio; sin scrim oscuro, un tema claro vuelve ilegible el texto.
- **Solución**: **Dibuja** dos gradientes (horizontal y vertical) usando `StyleTokens.scrimColor()`, dejando visible la derecha/arriba del escritorio con contraste controlado.

### `components/chrome/TopBar.qml`
- **Problema**: Una barra continua horizontal tapa innecesariamente la parte superior y no coincide con la estética modular de cápsulas separadas.
- **Solución**: `Item` contenedor transparente (sin fondo común) montado una sola vez en `ConsoleOverlay.qml` que **dibuja** tres cápsulas sólidas y opacas físicamente separadas (`radius: height / 2`): **Brand** izquierda (badge de 76 px con logo de 56 px alineado al borde izquierdo del pill de 44 px, `CircularProgressGlyph` Guide + `DUXSHELL`/`CONSOLE`; el SVG original se tinta con `#D0BCFF` en oscuro y `#5B3FA8` en claro), **Navigation** centrada (`InputGlyph` LB/RB fuera de la cápsula + píldora de acento interior sobre `ScreenRegistry` + `I18n`), y **Status** derecha (baterías de mando y portátil, reloj con `SettingsData.getEffectiveTimeFormat()` y precisión de segundos según preferencia, avatar circular de 76 px de `PortalService.profileImageUrl` como centro del anillo Start, sobresaliendo de un pill de 44 px).

### `components/chrome/FooterBar.qml` y `components/chrome/ActionHints.qml`
- **Problema**: Agrupar todos los hints en una sola barra o dentro de cada slide provoca reconstrucciones y falta de contraste sobre fondos claros.
- **Solución**: `FooterBar` se monta de forma persistente abajo a la derecha en `ConsoleOverlay.qml` y envuelve `ActionHints`, que **dibuja** cada hint como una tarjeta individual (`SlantedSurface` `role: "card"`) en `Flow` (`Qt.RightToLeft`) con superficie sólida/opaca de alto contraste como fallback cuando Wayland no ofrece blur por tarjeta.

### `components/primitives/glyphs/CircularProgressGlyph.qml`
- **Problema**: Los botones `Guide` y `Start` requieren un indicador circular de progreso reutilizable sin acoplarse a lógica de acciones.
- **Solución**: **Dibuja** un anillo anti-aliased vía `Canvas` con estados `idle`, `charging` y `completed`, `progress` `0.0..1.0` y duraciones desde `MotionTokens`.

### `components/chrome/ErrorBanner.qml`
- **Problema**: Si un slide falla al cargar en tiempo de ejecución, el overlay quedaría vacío sin explicar qué se rompió.
- **Solución**: **Dibuja** un panel de error de alto contraste (`z: 999`) con textos localizados vía `i18n` (`error.title`, `error.close_hint`), ruta del archivo fallido y mensaje de error.

### `components/primitives/surfaces/SlantedSurface.qml`
- **Problema**: Inclinar todo un `Item` deforma textos, iconos y cálculo de foco/hit-testing.
- **Solución**: **Dibuja** un `Rectangle` de fondo (`bgShape`) con `Matrix4x4` shear (`skewAngle`), borde por estado (`normal`, `focused`, `selected`, `disabled`) y mantiene `contentContainer` 100% recto; admite modo `borderOnly` para delinear imágenes sin taparlas.

### `components/primitives/surfaces/SlantedImage.qml`
- **Problema**: `clip: true` en QtQuick no recorta esquinas redondeadas ni paralelogramos sin deformar la imagen.
- **Solución**: **Dibuja** una `Image` recta enmascarada con `MultiEffect` (`maskEnabled: true`) contra un `SlantedSurface` estático (`visible: false; layer.enabled: true`), con soporte `fillMode`, gradiente inferior, fallback y borde de foco.

### `components/primitives/buttons/ActionButton.qml` y `FocusCard.qml`
- **Problema**: Evitar tarjetas o botones inline dentro de las pantallas.
- **Solución**: Extienden `SlantedSurface`; `ActionButton` **dibuja** un botón con `InputGlyph` opcional y etiqueta; `FocusCard` **dibuja** una tarjeta de carrusel con `title` y `subtitle`.

### `components/primitives/glyphs/InputGlyph.qml`
- **Problema**: Los SVGs de Kenney monocromáticos son blancos con recorte transparente y se volvían invisibles sobre fondos claros u oscuros sin badge.
- **Solución**: **Dibuja** un badge de 32 px con icono de 24 px, `surfaceContainerHighest` y texto `onSurface` para el fallback `<kbd>`. En modo `"dms"` el SVG toma un color por acción (`primary` para Accept/Guide/Start/Select, `error` para Refuse, `secondary` para Action, `tertiary` para Options); `"custom"` usa el color configurado y `"colored"` conserva un badge blanco para logos nativos.

### `components/primitives/text/SectionTitle.qml` y `TestText.qml`
- **Problema**: Estandarizar encabezados de sección y tarjetas de texto de prueba.
- **Solución**: **Dibujan** título + subtítulo (`SectionTitle`) o tarjeta de texto destacada (`TestText`) con tokens tipográficos de `Theme`.

### `components/widgets/CarouselView.qml`
- **Problema**: Un carrusel infinito con ítem central expandido, vecinos compactos y escalado responsivo sin duplicar lógica de foco.
- **Solución**: **Dibuja** un `PathView` circular controlado por `FocusZone.currentSubIndex`, con `MotionTokens` y `Binding` de `index`, `selected`, `focused` e `itemData` hacia el `delegate`.

### `screens/slides/TestScreen.qml` y `TestScreen2.qml`
- **Problema**: Validar la arquitectura visual y los 3 niveles ControlFriendly sin hardcodear UI en pantallas.
- **Solución**: `TestScreen.qml` ensambla `SectionTitle`, `ActionButton`, `SlantedImage`, `CarouselView` y `ActionHints`; `TestScreen2.qml` valida el cambio de slide (`LB`/`RB`). El antiguo `ItemOptionsModal` se retiró por no tener consumidores.

## Contratos de rendimiento y tema

- Solo la pantalla actual queda cargada al cerrar el overlay; `screenActive`
  pausa el trabajo de las pantallas ocultas.
- La surface del overlay permanece mapeada entre aperturas; la entrada anima
  solo la pantalla y el chrome queda estático.
- Los modales ocultos se limitan con `ownerActive`; `AudioControlService` solo
  construye snapshots con `live: true`; las listas largas se virtualizan.
- Clave pública, índice visual y destino de selección se mantienen sincronizados.
- El contraste usa pares M3 (`onSurface`, `onSurfaceVariant`, `onPrimary`,
  `secondaryContainer`/`onSecondaryContainer`, `outlineVariant`); no se usa el
  acento como texto sobre sí mismo.
- Los iconos de UI vienen de `iconsconfig.ui`; las primitivas no importan
  `qs.DCommon`.

### `services/CaptureService.qml` y flujo de Capturas (`CapturesScreen`)
- **Problema**: La pantalla de Capturas necesita listar capturas y álbumes reales del vault, ejecutar acciones de captura/grabación/replay y mantener sincronizada la selección sin abrir un socket propio.
- **Solución**: `services/CaptureService.qml` consume `DconsoleBridge` (`vault.list`, `vault.albums`, `capture.status`, `capture.screenshot`, `capture.start`/`stop`, `capture.replay`, `vault.set_favorite`, `vault.set_album`) y se refresca con `vault.indexed` solo cuando `live` está activo. `CapturesScreen.qml` ensambla `CapturePreview` (X expande con `CaptureExpandedModal`), `CaptureActions` (columna de acciones y estado), `CaptureGameArt` (carátula cuando hay juego asociado) y `CaptureLCarousel` (`CaptureTile` en L con cursor fijo en `cursorSlot`, elemento seleccionado más ancho y desplazamiento circular; Y abre `CaptureOptionsModal`).

### `services/AchievementService.qml` y flujo de Logros (`AchievementsScreen`)
- **Problema**: La pantalla de Logros necesita consultar juegos y logros reales de RetroAchievements desde `dconsole`, cachear carátulas y badges locales, y navegar decenas de logros sin sobrecargar la vista.
- **Solución**: `services/AchievementService.qml` consume `DconsoleBridge` (`ra.games`, `ra.game_achievements`) cuando `live` está activo y cachea detalles e iconos (`badge_unlocked_path` / `badge_locked_path` / `image_box_art_local`). `AchievementsScreen.qml` ensambla `AchievementGameCard` (portada + cambio de juego), `AchievementInfoPanel` (detalle del logro seleccionado y progreso del juego) y `AchievementBadgeGrid` (`GridView` virtualizado con `AchievementBadgeTile`).

### `services/SettingsService.qml` y flujo de Configuración (`SettingsScreen`)
- **Problema**: La pantalla de Configuración necesita ajustar en vivo la UI de DuxConsole (`uiconfig.json`), la configuración del daemon `dconsole` (`config.get` / `config.set`), el perfil/suspensión/vibración del mando y ejecutar `dconsole doctor`.
- **Solución**: `services/SettingsService.qml` lee/escribe `uiconfig.json` mediante `FileView` (disparando recarga en caliente en `I18n`, `StyleTokens` y `MotionTokens`), despacha `config.get`/`config.set` vía `DconsoleBridge`, delega acciones del mando/vault a `ControllerService` y `CaptureService`, y ejecuta `dconsole doctor --json` mediante `Process`. `SettingsScreen.qml` muestra una cuadrícula 2×2 de categorías; cada tarjeta abre el modal reutilizable `SettingsModal`, que presenta las opciones de esa categoría.

## Módulos no conectados al flujo activo

Estos QML se conservan como prototipos o capacidades futuras; no se alcanzan
desde `ConsoleDaemon` ni desde las pantallas registradas. No se consideran
código muerto y no deben presentarse como parte del flujo vigente:

- **Laboratorio/chrome**: `TestScreen2`, `ModalPanel`, `Toast`, `FocusCard`,
  `TestText`.
- **Ventanas**: `WindowInfoCards` y sus tarjetas de detalle.
- **Logros y biblioteca**: `Achievement*`, `Collection*`,
  `LibraryHero`, `SocialStatusCard`, `DeviceStrip`, `CommandPreview`.
- **Otros**: `OrbitWheel`.

`ItemOptionsModal` se retiró por no tener consumidores. Cualquier módulo de esta
lista que pase a producción debe retirarse de aquí y documentarse en su sección
correspondiente.
