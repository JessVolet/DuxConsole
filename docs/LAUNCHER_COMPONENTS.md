# DuxConsole — Diseño de componentes: Launcher y Capturas

Documento de diseño previo a la implementación. Define lenguaje visual, medidas,
interacción de mando, estados de carga y criterios de aceptación para el launcher
(Inicio + Biblioteca + Detalle) y Capturas. No describe código.

Base: lienzo de `ScreenBase` 1600×860, `StyleTokens`, `MotionTokens`,
`SlantedSurface`/`SlantedImage`/`TransformSurface`, `FocusZone`/`LayerManager`/
`NavigationManager` e `inputconfig.json`.

---

## 1. Principios

- **Consola primero**: se navega con D-pad, A/B/Y/X, LT/RT y stick derecho.
  Todo debe entenderse a distancia y sin cursor.
- **Un solo overlay**: nada de ventanas nuevas. Todo vive en capas del overlay.
- **Carga mínima**: Inicio solo pide lo local y acotado. Biblioteca pagina.
  Detalle y Capturas cargan al entrar.
- **Cero reflow**: skeletons e imágenes comparten la geometría final.
- **Foco estable**: refrescar datos no reconstruye la pantalla ni salta al inicio.
- **Una autoridad por dato**: `dconsole` manda; DMS sigue siendo audio, media y tema.

Fuera de alcance: noticias, ofertas, catálogo comercial y cualquier feed externo.

---

## 2. Navegación objetivo

Tabs visibles, en orden:

1. Inicio
2. Sonido
3. Biblioteca
4. Capturas
5. Configuración

Ocultas / capas:

- **Logros**: desde Biblioteca y desde Detalle de juego.
- **Social DxViolet**: desde Inicio y Configuración; el foro vive dentro.
- **Detalle de juego**: capa sobre Inicio/Biblioteca.
- **Perfiles, remap y tester**: dentro de Configuración.
- **Visor de capturas**: capa sobre Capturas.

`ScreenRegistry` debe reflejar esto; hoy “Logros” es tab y no existe Biblioteca.

---

## 3. Sistema visual

### 3.1 Lienzo y márgenes

- Lienzo: **1600×860**.
- Márgenes laterales: **40 px** → ancho útil **1520 px**.
- Margen superior/inferior: **24 px** → alto útil **812 px**.
- En 720p, `ScreenBase.contentScale ≈ 0.70`.
- Ningún texto informativo por debajo de **16 px** de diseño (≈ 11 px a 720p).

### 3.2 Tipografía

Se implementa con tokens de `Theme` y multiplicadores, nunca con píxeles sueltos.

| Rol | Diseño | Token base | Uso |
|---|---|---|---|
| Hero | 48–56 px | `fontSizeXXLarge * 1.9` | Título de juego en Inicio/Detalle |
| Pantalla | 34 px | `fontSizeDisplay` | Biblioteca, Capturas |
| Sección | 24 px | `fontSizeXLarge * 1.2` | Rails y secciones del detalle |
| Tarjeta | 19 px | `fontSizeLarge * 1.2` | Título de juego |
| Cuerpo | 18 px | `fontSizeLarge * 1.12` | Botones, descripciones |
| Meta | 16 px | `fontSizeLarge` | Plataforma, tiempo, fecha |
| Micro | 13–14 px | `fontSizeSmall` | Badges cortos, contadores |

### 3.3 Espaciado

Se usan los tokens existentes: `spacingXS 4`, `spacingS 8`, `spacingM 12`,
`spacingL 16`, `spacingXL 24`. Los gutters de rail/grid son **24 px**
(`spacingXL`).

### 3.4 Superficies inclinadas

- Tarjetas: `contained: true` obligatorio, `skewAngle` de `StyleTokens` acotado a
  **−6°** para pósters altos.
- El texto nunca se pinta sobre el paralelogramo sin descontar
  `safeHorizontalInset`; el pie de la tarjeta es rectangular.
- Foco: borde **3 px** `primary`; seleccionado **2 px** `outlineVariant`/`primary`.
- Nada de `accentColor` sobre `accentColor` ni blanco hardcodeado.
- `MultiEffect` de máscara solo en elementos visibles del viewport; en grids
  grandes se usa forma ligera sin blur.

### 3.5 Colores y estados

Roles M3 de `StyleTokens`:

- Neutro: `m3SurfaceHighest` + `m3OnSurface`, borde `m3OutlineVariant`.
- Foco: borde `primary`, fondo `m3SurfaceHigh`.
- Seleccionado: `secondaryContainer` + `onSecondaryContainer`.
- Deshabilitado: `disabledSurfaceColor()` + `disabledOnSurfaceColor()`.
- Stale: borde `outlineVariant` + badge discreto.
- Error: `errorColor` + contenedor tonal.
- Progreso/subida: `secondaryContainer` con barra `primary`.

---

## 4. Imágenes

`dconsole` puede entregar varias piezas; no siempre están todas.

| Pieza | Aspecto | Uso | Origen |
|---|---|---|---|
| `cover` | 2:3 | Tarjeta, grid | `cover_path`, SGDB `grid` |
| `hero` | 16:9 | Cabecera, fondo del hero | `hero_path`, SGDB `hero` |
| `logo` | libre | Sobre el hero, opcional | SGDB `logo` |
| `icon` | 1:1 | Badge, filas compactas, sesión | SGDB `icon`, icono XDG |
| `thumb` | 16:9 | Capturas | `thumb_path` |
| `path` | original | Visor | `path` |
| `avatar` | 1:1 | Social | `avatar_url` |
| `badge` | 1:1 | Logros | ruta local RA |

Reglas:

- Fallback estricto: **hero → cover → icon → iniciales + plataforma**.
- `MediaImage` bloquea el aspecto; el skeleton ocupa el mismo hueco.
- SGDB no se consulta automáticamente. Solo con acción explícita en Detalle.
- `logo` solo se pinta si existe.
- Sin blur a pantalla completa; el scrim del hero es un gradiente.

---

## 5. Inicio

Dos modos sobre la misma pantalla.

### 5.1 Modo juego (sesión/ventana activa)

Mantiene el Home aprobado: ventana seleccionada, carrusel de ventanas y media
card. No se toca su comportamiento.

### 5.2 Modo launcher (sin sesión)

Presupuesto vertical (812 px):

```text
Fila superior: Hero 180 px + Media card 104 px (derecha)
Rail 1:        306 px  (cabecera 40 + tarjeta 164×246 + foco 190×285)
Rail 2:        306 px
Gaps:          16 + 16
Total:         824 → ajustar hero a 168 o rails a 298
```

```text
┌──────────────────────────────────────────────────────────────┐
│ HERO (1080×180)                              [Media card]    │
│ Portada/hero de fondo · título · plataforma · última sesión  │
│ [A Continuar]  [Y Opciones]                                  │
├──────────────────────────────────────────────────────────────┤
│ Continuar jugando                                   Ver todo │
│ [ 164×246 ] [ ] [ ] [ ] [ ] [ ] [ ] peek                     │
├──────────────────────────────────────────────────────────────┤
│ Favoritos / QuickPlay                               Ver todo │
│ [ 164×246 ] [ ] [ ] [ ] [ ] [ ] [ ] peek                     │
└──────────────────────────────────────────────────────────────┘
```

- Hero: `library.home.continue_playing[0]` → `most_played[0]` → `favorites[0]`
  → QuickPlay.
- Rail 1: `continue_playing`, fallback `most_played`.
- Rail 2: `quickplay.history` si existe; si no, `favorites`.
- “Ver todo” abre Biblioteca con el filtro correspondiente.
- Sin estadísticas en cajas grandes. Como máximo una `StatLine` compacta.
- Sin noticias, sin social obligatorio, sin logros.
- Foco inicial: **acción primaria del Hero**. Nunca la media card.
- Carga: `session.active`, `library.home`, `quickplay.history`. Nada más.
- Estados: skeleton de hero + 2 rails; vacío con “Abrir Biblioteca”.

---

## 6. Biblioteca

```text
┌──────────────────────────────────────────────────────────────┐
│ BIBLIOTECA (148)                                             │
│ [Buscar… 440×52]     [Orden: Recientes]     [Logros]         │
│ [Todos] [Instalados] [Favoritos] [Steam] [ROMs] [Sin jugar]  │
├──────────────────────────────────────────────────────────────┤
│ [220×330] [220×330] [220×330] [220×330] [220×330] [220×330]  │
│ [220×330] [220×330] [220×330] [220×330] [220×330] [220×330]  │
│ Mostrando 1–12 de 148                                        │
└──────────────────────────────────────────────────────────────┘
```

- Grid virtualizado de **6 columnas** (`220×330`, gap 24). Dos filas visibles.
- Paginación `library.list` con `limit: 24`, `offset`; siguiente página al 75 %
  del scroll. Nunca toda la biblioteca.
- Filtros: chips (`Instalados`, `Favoritos`, `Steam`, `Emuladores`, `Sin jugar`,
  `Enviciaos`, `Olvidados`) y orden.
- Búsqueda: campo + teclado físico; teclado en pantalla (OSK) en una fase
  posterior. Sin OSK, los chips permiten navegar sin teclado.
- `library.sync` y `library.enrich_artwork` con `ProgressBanner`, error visible
  y sin reintento automático.
- Foco inicial: primera tarjeta del grid. `D-pad Up` sube a filtros, luego a
  búsqueda.
- `LT/RT`: salto de una página (12 juegos). `A`: abrir Detalle. `X`: favorito.
  `Y`: opciones (Jugar, Detalle, Logros, Ocultar).
- Preservar el `gameId` enfocado al paginar o refrescar.

---

## 7. Detalle de juego

Capa `"game-detail"` de **1440×780**, sobre la pantalla origen.

```text
┌──────────────────────────────────────────────────────────────┐
│ HERO 16:9 (1400×320) · logo/título · plataforma · horas      │
│ [A Jugar] [X Favorito] [Y Opciones] [Logros]                 │
├───────────────────────────────────┬──────────────────────────┤
│ Sesiones recientes                │ StatLine                 │
│  · Ayer · 1 h 42 min              │ Horas · Logros · Estado  │
│  · Hace 4 días · 58 min           │                          │
│                                   │ Compatibilidad / arte    │
│ Logros recientes                  │ [Buscar arte (SGDB)]     │
└───────────────────────────────────┴──────────────────────────┘
```

- Carga al abrir: `library.detail`, `session.recent`, `ra.game_achievements`.
- SGDB solo bajo acción explícita (`sgdb.search`/`sgdb.apply`).
- Cada `DetailSection` tiene su propio loading/empty/error; una sección no
  bloquea a las demás.
- `B` cierra y restaura el foco exacto en la tarjeta de origen.
- `I.Select` también abre el detalle desde una tarjeta (además de `Y → Detalle`).

---

## 8. Capturas

```text
┌──────────────────────────────────────────────────────────────┐
│ CAPTURAS (24)                          [ProgressBanner]      │
│ [Todas] [Clips] [Subidas] [Juego A (14)] [Juego B (6)]       │
├───────────────────────────────────┬──────────────────────────┤
│ [312×220] [312×220] [312×220]     │ PREVIEW 468×263          │
│ [312×220] [312×220] [312×220]     │ Juego · 1920×1080 · Hoy  │
│ [312×220] [312×220] [312×220]     │ [A Ver] [X Subir]        │
│                                   │ [Y Acciones]             │
└───────────────────────────────────┴──────────────────────────┘
```

- `vault.list` con `limit: 50` (predeterminado del contrato). **No hay cursor:
  no se implementa scroll infinito.** Si se alcanza el tope, aviso: “Mostrando
  las 50 más recientes · filtra por álbum para ver anteriores”.
- `vault.albums` alimenta los chips.
- Preview lateral con debounce de 80 ms al mover el foco.
- Acciones reales: ver, favorito (`vault.set_favorite`), álbum
  (`vault.set_album`), compartir por KDE Connect (`vault.share`), subir a
  DxViolet (`social.upload_media`).
- **No existe borrar captura en el contrato actual.** No se diseña botón de
  eliminar hasta que el backend lo exponga.
- `social.upload_media` aún no está en un commit de `dconsole`: se trata como
  capacidad opcional; si falla, error claro y reintento manual.
- Captura de escritorio (`desktop: true`) requiere `ConfirmDialog`.

---

## 9. Componentes compartidos

| Componente | Función | Medidas | Estados | Mando |
|---|---|---|---|---|
| `SkeletonBlock` | Placeholder con geometría final | Igual al huésped (2:3, 16:9, 1:1, línea) | loading | No enfocable |
| `StatePanel` | loading/empty/error/stale | Full 640×280 · banner 1520×56 | 4 estados | `A` en el CTA |
| `MediaImage` | Imagen con fallback y skeleton | Aspecto fijo | loading/ready/fallback/error | Pasivo |
| `MetaLine` | Plataforma · tiempo · fecha | Alto 24 | normal/stale | Pasivo |
| `BadgeChip` | Estado/plataforma/fuente | Alto 28–32 | neutral/accent/primary/error | Pasivo |
| `ToastHost` | Avisos efímeros | 320–460×52–72, arriba-derecha | info/success/warn/error | No roba foco |
| `ConfirmDialog` | Confirmación destructiva | 560×260–320 | open/busy/error | Foco en Cancelar; `A` confirma, `B` cancela |
| `ProgressBanner` | Sync/subida en curso | 480×56 | active/completed/failed | `A` cancela/reintenta si aplica |

Reglas:

- Skeleton tras **150 ms** de gracia; si ya hay caché, cero skeleton y banner
  `stale`.
- Crossfade 180 ms (`fadeInDuration`).
- Toasts: máximo 2, 2.6 s; errores de mutación 4 s.
- Nunca se reintenta automáticamente una mutación.

---

## 10. Componentes del launcher

| Componente | Función | Medidas | Estados | Mando |
|---|---|---|---|---|
| `GameCard` | Juego en rail/grid | Rail 164×246 (foco 190×285); grid 220×330 | loading/normal/focused/selected/disabled | `A` acción, `X` favorito, `Y` opciones, `Select` detalle |
| `GameRail` | Carrusel 1D | 1520×306; 6 + peek | loading/empty/error/stale | `LT/RT` cicla; `U/D` sale |
| `GameHero` | Protagonista de Inicio | 1080×180 | loading/active-session/empty | `A` primaria; `Y` opciones |
| `GameGrid` | Catálogo paginado | 1520×640; 6 cols | loading/paginating/empty/error/stale | `D-pad` 2D; `LT/RT` página |
| `SearchField` | Búsqueda | 440×52 | idle/focused/query | `A` edita; `X` limpia |
| `FilterChip` | Filtro | 40 px alto | normal/focused/selected | `LT/RT` cicla; `A` aplica |
| `GameDetailPanel` | Detalle | 1440×780 | loading/ready/partial-error/launching | `A` Jugar; `B` vuelve |
| `DetailSection` | Bloque del detalle | 100% × mín. 120 | loading/empty/error/ready | Scroll/foco interno |
| `SessionRow` | Sesión reciente | 100% × 56 | normal/active | Informativa |
| `StatLine` | Métricas compactas | 100% × 68 | loading/ready/unavailable | No enfocable |

---

## 11. Componentes de Capturas

| Componente | Función | Medidas | Estados | Mando |
|---|---|---|---|---|
| `CaptureCard` | Miniatura | 312×220 (3 cols) o 362×252 (4 cols) | loading/normal/focused/error-thumb | `A` ver; `X` subir; `Y` acciones |
| `CaptureGrid` | Rejilla acotada | 980×620 o 1520×620 | loading/empty/error/capped | `D-pad` 2D; `LT/RT` página |
| `AlbumChipRow` | Álbumes | 1520×48 | normal/focused/selected | `LT/RT` cicla |
| `CapturePreview` | Inspector lateral | 516×620 | empty/ready/loading-media | `D-pad` derecha a acciones |
| `CaptureActions` | Acciones | 468×216 | ready/uploading/uploaded/disabled | `A` ejecuta; destructivas con confirmación |
| `UploadBadge` | Estado de subida | 28–136×28 | local/queued/uploading/uploaded/failed | Pasivo |
| `MediaViewer` | Visor de capa | 1440×810 | loading/image/clip/error | `A` play; `LT/RT` navega; `B` vuelve |

`MediaViewer` con vídeo queda **condicionado** a que QtMultimedia esté
disponible en el runtime de Quickshell. Si no, primera versión solo imagen +
metadatos y el clip se abre con el visor externo que decida DMS.

---

## 12. Mapa de controles

| Superficie | A | B | Y | X | D-pad | LT/RT | LB/RB |
|---|---|---|---|---|---|---|---|
| Inicio · Hero | Continuar/Jugar | Cerrar overlay | Opciones del juego | Media player (si hay) | Baja a rail | Cicla rail inferior | Cambia tab |
| Inicio · Rail | Abrir Detalle | Cerrar overlay | Opciones | Favorito | U/D entre hero, rails y media | Cicla tarjetas | Cambia tab |
| Biblioteca · Grid | Abrir Detalle | Cerrar overlay | Opciones | Favorito | 2D por celdas | Salta página | Cambia tab |
| Biblioteca · Filtros | Aplicar filtro | Cerrar overlay | Logros | Limpiar filtros | U/D entre búsqueda, filtros, grid | Cicla filtros | Cambia tab |
| Detalle | Jugar | Volver y restaurar foco | Opciones (SGDB, fijar) | Favorito | Navega acciones/secciones | Salta sección | Bloqueado |
| Capturas · Grid | Ver | Cerrar overlay | Acciones | Subir | 2D; derecha a preview | Salta página | Cambia tab |
| Capturas · Preview | Ver | Cerrar overlay | Acciones | Subir | Izquierda vuelve al grid | Cicla álbum | Cambia tab |
| MediaViewer | Play/pausa o HUD | Volver | Acciones | Subir | Pan/zoom con stick | Anterior/siguiente | Bloqueado |
| ConfirmDialog | Confirmar enfocado | Cancelar | — | — | L/R alterna botones | — | Bloqueado |

Glifos: `I.Accept`, `I.Refuse`, `I.Options`, `I.Action`,
`I.ActionOption.L/R` (LT/RT) e `I.ActionSlide.L/R` (LB/RB). Nunca literales.

---

## 13. Interacciones creativas (con límites)

1. **Ruedas orbitales con stick derecho**
   `Guide + RB` → QuickWheel, `Guide + LB` → SystemWheel. Máximo 8 sectores.
   Usa `engageRadius 0.40` / `releaseRadius 0.30`. Nada de listas con scroll.
2. **Menú anclado a la tarjeta con `Y`**
   El badge `Y` se transforma en un menú de 3–5 acciones junto a la tarjeta
   (`TransformSurface`), sin modal centrado. Más de 5 → Detalle.
3. **Teclado en pantalla (OSK)**
   Solo si se necesita búsqueda sin teclado físico. `D-pad` mueve teclas,
   `X` borra, `Y` espacio, `LT/RT` cursor. Fase posterior.
4. **Salto de página con LT/RT en grids**
   Pill temporal “H · 42/148”; no abre capa ni bloquea.
5. **Stick derecho en el visor**
   Zoom/pan en imagen, scrub en clip, `R3` resetea. Solo en `media-viewer`.

No se usa el stick derecho para mover listas: drift e imprecisión.

---

## 14. Carga, skeletons y estados

| Regla | Comportamiento |
|---|---|
| Arranque | Solo `session.active`, `library.home`, `quickplay.history`, `capture.status`, `compositor.state` |
| Sección | Al entrar: su snapshot. Social/logros solo al abrir |
| Gracia skeleton | 150 ms antes de mostrarlo |
| Skeleton mínimo | 280 ms + crossfade 180 ms |
| Caché stale | Render inmediato + banner no bloqueante; cero skeleton |
| Reconexión | Snapshot de la vista activa; las ocultas al volver |
| Timeout IPC | 4 s → stale/offline con reintento manual |
| Mutaciones | Sin reintento automático; una petición en vuelo por recurso |
| Foco | Identidad por `gameId`/`captureId`/`windowId`; no `clear()+append()` si el orden no cambió |

---

## 15. Riesgos técnicos

| Riesgo | Mitigación |
|---|---|
| `vault.list` sin cursor | Límite 50 + filtros por álbum + aviso; no fingir scroll infinito |
| `social.upload_media` no commiteado | Capacidad opcional; error claro; reintento manual |
| Vídeo en QML | Validar QtMultimedia; si no, imagen + visor externo |
| `MultiEffect` en grids | Máscara solo en viewport; forma ligera en celdas |
| OSK | Fase propia; primera versión con teclado físico y chips |
| Textos largos (es/de) | Elipsis, máximo 2 líneas, `FooterBar` multilínea |
| 720p | Mínimos tipográficos y 6 columnas como máximo |
| Sin borrar capturas | No diseñar la acción hasta que exista en el contrato |

---

## 16. Criterios de aceptación

1. Inicio abre con foco en el Hero, nunca en la media card.
2. 0 px de reflow al pasar de skeleton a imagen.
3. 0 títulos que sangren fuera del paralelogramo con 50 caracteres.
4. Al paginar o refrescar se conserva el `gameId`/`captureId` enfocado.
5. `B` restaura el foco exacto en todos los flujos de capa.
6. Contraste AA en tema claro y oscuro.
7. Controles del footer coinciden con la acción real de cada botón.
8. Capturas no muestra scroll infinito ni acción de borrar.
9. Biblioteca no pide el catálogo completo ni detalles.
10. Inicio no pide logros, social ni noticias.

---

## 17. Orden de construcción

1. `SkeletonBlock`, `StatePanel`, `MediaImage`.
2. `MetaLine`, `BadgeChip`, `ToastHost`, `ConfirmDialog`, `ProgressBanner`.
3. `GameCard`, `GameRail`, `GameHero`.
4. Inicio con fixtures; revisión visual.
5. `GameGrid`, `SearchField`, `FilterChip`; Biblioteca.
6. `GameDetailPanel`, `DetailSection`, `SessionRow`, `StatLine`.
7. `CaptureCard`, `CaptureGrid`, `AlbumChipRow`, `CapturePreview`,
   `CaptureActions`, `UploadBadge`, `MediaViewer`.

Decisiones abiertas antes de programar:

- Confirmar 6 columnas en Biblioteca y 164×246 en rails.
- Confirmar si `Select` abre Detalle además de `Y → Detalle`.
- Validar QtMultimedia antes de prometer reproducción de clips.
- Decidir si el OSK entra en la primera versión de Biblioteca o después.
