# Migración a `dconsole` v1

Estado: en curso. Este documento fija el orden y las fronteras de la migración
del plugin al backend `dconsole`. `dconsole` es la autoridad de hardware,
compositor, sesiones, capturas, biblioteca y social; DMS sigue siendo la
autoridad de media, audio, letras y tema.

## 1. Frontera de responsabilidades

| Área | Autoridad | Consumidor en el plugin |
|---|---|---|
| Captura evdev, grab, hotplug, remap, perfiles, shortcuts de sistema, rumble, LED, telemetría | `dconsole` | `DconsoleBridge` → `ControllerService` |
| Semántica de UI (`I.*`), holds, repetición, teclado, acordes de UI | `InputManager` | `ConsoleOverlay` y pantallas |
| Ventanas, workspaces y outputs | `dconsole` (`compositor.*`, `window.*`) | `WindowManager` (adaptador) |
| MPRIS/media/letras | DMS | `MediaService`, `LyricsAdapter` |
| Audio y volumen | DMS | `AudioControlService` |
| Tema, motion, foco, capas | DMS/plugin | `StyleTokens`, `MotionTokens`, `NavigationManager` |

Reglas derivadas:

- Un solo socket: `DconsoleBridge` es el único cliente QML de `dconsole`.
- Los servicios QML no abren sockets; piden comandos al bridge y escuchan `event(topic, data)`.
- `InputManager` no controla hardware ni ejecuta shortcuts de sistema.
- `WindowManager` no habla con Niri/Hyprland directamente.
- No se duplican biblioteca, logros ni social con datos de DMS.

## 2. Protocolo

Envoltura v1:

```json
{"v":1,"id":"q12","type":"command","action":"compositor.state"}
{"v":1,"type":"response","id":"q12","ok":true,"data":{}}
{"v":1,"type":"event","topic":"controller.input","data":{}}
```

- Parámetros planos; no existe `params`.
- Respuestas fuera de orden: se correlacionan por `id`.
- `dconsole` mantiene mensajes legacy (`{"type":"overlay"}` y `button`/`axis`/`status`).
  El bridge los acepta y los republica como `event` para no romper daemons viejos.
- Estado del overlay se envía como `{"v":1,"id":...,"type":"overlay","active":bool}`,
  que el daemon actual y el legacy entienden.

## 3. Fases

### Fase 1 — Bridge y controller (hecha en este cambio)

- [x] `DconsoleBridge` v1: `sendCommand(action, params, callback)`, correlación por
  `id`, watchdog de timeout, `event(topic, data)`, `response(...)`, modo legacy.
- [x] `ControllerService`: estado, dispositivos, perfil, batería y comandos de
  controller (perfiles, remap, shortcuts, rumble, LED, power-off, autosleep).
- [x] `InputManager` recibe `controller.input` normalizado y mantiene holds,
  repetición, teclado y acordes.
- [x] TopBar muestra la batería real del mando.
- [x] Tests de routing v1, legacy y telemetría.

### Fase 2 — Compositor (hecha en este cambio)

- [x] `WindowManager` pasa a ser adaptador de `compositor.state` y
  `compositor.*_changed`.
- [x] Acciones `window.focus`, `window.move_to_monitor`,
  `window.move_to_workspace`, `window.toggle_fullscreen`, `window.close`.
- [x] IDs de ventana/workspace a `string` en todo el frontend.
- [x] Se elimina el socket Niri duplicado.
- [x] `is_active_game`/`game_id` quedan disponibles para el Home.

### Fase 3 — Sesiones y Home dual (hecha en este cambio)

- [x] `SessionService` con `session.active`, eventos
  `session.starting|started|failed|ended`, `session.stop` y reset al desconectar.
- [x] `HomeScreen` alterna el contenido de juego actual con
  `LauncherHomeContent` cuando no hay sesión. Sin `dconsole` disponible se
  conserva el Home anterior para no perder las ventanas.
- [x] `LibraryService` con `library.home`, `quickplay.history`, lanzamiento y
  favoritos; refresco al activarse, tras `library.synced` y al terminar sesión.
- [x] Launcher: hero (continuar/más jugado), estantería principal, segunda
  estantería (QuickPlay si existe, si no favoritos), estadísticas y estados
  loading/empty/error.
- [x] Flujo `library.launch`/`quickplay.launch` → cerrar overlay; la sesión
  activa conmuta el Home a la vista de juego.
- [ ] `session.recent`/`session.stats` y una pantalla de biblioteca completa.
- [ ] Social (DxViolet) y capturas recientes en el launcher.
- [ ] Detección de juegos externos por `compositor.windows` +
  `is_active_game`, o toggle manual.

### Fase 4 — Game Mode (pendiente)

- [ ] `GameModeService`: snapshot de barras/dock/inhibit antes de ocultar y
  restauración exacta al salir.
- [ ] Resolver barras island (`BAR_IS_ISLAND`): fallback por configuración o
  game mode nativo de DMS.
- [ ] Persistir snapshot para sobrevivir reinicios de DMS.

### Fase 5 — Capturas, biblioteca, logros y social (pendiente)

- [ ] `CaptureService` + `VaultService` (`capture.*`, `vault.*`).
- [ ] `LibraryService` (`library.*`, `steam.*`, `sgdb.*`).
- [ ] `AchievementService` (`ra.*`).
- [ ] `SocialService` (`social.*`).
- [ ] `ConfigService` (`config.*`, `hooks.*`, `daemon.logs`).

## 4. Impacto de IDs `string`

`dconsole` identifica ventanas (`"0x1234"`) y workspaces (`"3"`) con strings.
La migración toca, de una vez:

- `WindowCarousel.selectedWindowId` y sus señales.
- `HomeScreen`/`TestScreen.modalTargetWindowId`.
- `WindowActionsPanel.targetWindowId`/`lockedWindowId`.
- `WindowOptionsModal.targetWindowId`.
- `ListModel` del carrusel (el `id` ya no se convierte a `Number`).
- Tests de carrusel y ventanas.

Nada de comparaciones numéricas (`< 0`, `=== -1`) sobre IDs: el centinela es `""`.

## 5. Riesgos abiertos

- `dconsole` aún tiene cambios sin commitear; el bridge tolera campos nuevos pero
  no se debe integrar contra un contrato que siga cambiando.
- Los acordes `I.QuickWheel`/`I.SystemWheel` de `inputconfig.json` no tienen
  consumidor todavía; no son shortcuts de sistema, así que no chocan con
  `set_shortcut`, pero hay que implementarlos o retirarlos.
- `session.active` sólo conoce juegos lanzados por `dconsole`; los juegos
  externos requieren compositor o toggle manual.
- Las barras island no aceptan `bar hide`; Game Mode necesita fallback.
