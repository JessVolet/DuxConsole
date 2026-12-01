# Audio widgets

## Public components

- `AudioAppCarousel` / `AudioAppTile`: horizontal application carousel built
  on the same `CarouselView` as Home. LT/RT cycles the selected app; the right
  stick and R3 control its volume/mute. Selection never launches the app.
- `AudioOutputSelector`: independent output model and selection. LT/RT browse,
  A activates, Y opens options. Its heading names the selected device even when
  a different device is still active.
- `AudioInputSelector`: independent input model, selection and pinning with the
  same interaction contract. Input actions do not change output state.
- `VolumeKnob`: controlled primitive for normalized volume/mute; no service
  imports. Circle, pointer and thick 270-degree arc. It can be connected to any
  volume owner, including MPRIS, without importing the audio adapter.
- `AngularVolumeKnob`: reusable widget that composes the primitive with the
  angular input controller. Primitives never import core/interaction.
- `AudioControls`: composition of one knob, the app carousel, Home's media
  card and the two device lists, mounted by `screens/slides/AudioScreen.qml`
  under the existing Sound tab. `AudioScreen` mounts `MediaPlayerModal` with
  `ContainerTransform` anchored to the media card.
- `AudioPanel`: Material 3 tonal section surface (rounded, no normal outline)
  used as a background around the knob stage, mixer and device lists.
- `MediaPlayerCard`: Home's media card, reused by Sound with `zoneId:
  "sound-media"`. X expands the same `MediaPlayerModal`.
- `AudioTargetList` / `AudioListItem`: one Material 3 list per zone. LT/RT
  cycle the selection, A activates devices, Y opens supported options; rows
  keep their identity through model updates via a stable ListModel.

## Sound tab layout

The composition follows the Home language:

- Header: screen title plus the active output and input names with their volume.
- Left: the absolute-angle knob on top and the application carousel at the
  bottom, the latter using the same `CarouselView`/`SlantedSurface` cards as
  Home's window carousel.
- Right: Home's `MediaPlayerCard` on top, followed by the output and input
  lists. The player and both device panels share the same 360 px width.
- The app carousel is the default focus. LT/RT cycles apps; the right stick and
  R3 control the focused app's volume and mute.
- D-pad links the modules explicitly: carousel ↔ media card ↔ outputs ↔ inputs.
- Opening the media card pushes the existing `media-player` layer through
  `mediaExpandRequested`; the screen owns that modal.
- While the media card or its modal holds focus there is no audio target, so
  the knob stays disabled and the stick is ignored.
- Fixed sizes are authored at 1600×860; `ScreenBase` scales the composition.

Each carousel publishes `selectedKey`, `selectedTarget` and `focusZone`.
Requests are `volumeRequested(key, value)`, `muteRequested(key, muted)`,
`activationRequested(key)` and `optionsRequested(key, sourceItem)`.
Standalone consumers connect these signals themselves; AudioControls provides
that wiring. Use distinct zone IDs for multiple instances of the same widget.

## Backend and selection

The composition root injects DMS AudioService into `AudioControlService`.
The adapter balances references while the Sound tab is live, never creates a
second PipeWire backend, and resolves every operation against current nodes.
Missing targets and unknown key kinds cannot alter another device.

Normalized snapshots contain `key`, `kind`, `title`, `subtitle`, `volume`,
`maxVolume`, `muted`, `canSetVolume`, `canMute`, `active`, `pinned`, `hasOptions`.
Volume is linear: 1.0 means 100%. Device limits are supplied by DMS. The knob's
minimum/maximum are caller-controlled, and backend limits remain authoritative.

Applications group playback streams by application identity, then binary,
process ID or stream name/ID fallback. A group displays its maximum stream
volume; setting it changes all current streams in that group to the requested
value, each clamped to its own limit. Mute affects only that group. This is not
the MPRIS player-volume API and not the global output volume.

Device keys use kind plus backend name, not a transient index. Pinned devices
sort first with stable pin order; multiple pins are allowed. Input and output
pin sets are separate. DMS plugin state persists them as `audio.inputPins` and
`audio.outputPins`. Missing pins are retained but never create fake devices.

The generic CarouselView now supports `orientation: Qt.Vertical`; horizontal
defaults and window-carousel consumers retain their previous geometry.
AudioTargetCarousel maintains a ListModel and selection key across reactive
updates, avoiding wholesale model replacement on each volume event.

## Device options

AudioDeviceOptions uses TransformSurface, the existing LayerManager and inert
contract. Its target key is captured when Y opens the panel. B returns focus.
Pinning is offered for both kinds. Output ports/profiles come directly from
DMS `outputChoices`/`activateOutputChoice`, refreshed on opening. The current
DMS facade has no equivalent generic input-port choices, so the input panel
does not invent unsupported port/profile operations. Backend failures surface
through the composition's localized error state.

## Absolute right-stick control

`AngularVolumeKnob.handleStick(x,y)` takes normalized axes, x right-positive and y
down-positive. AngularKnobController uses atan2(x,-y): lower-left (-135 degrees)
is zero, up is halfway, lower-right (+135 degrees) is full range. The lower
90-degree gap is excluded. There is no speed/rate-based volume adjustment.

- Neutral below releaseRadius preserves the last value and rearms input.
- Movement must exceed engageRadius to start; separate thresholds prevent
  chatter. `inputconfig.json.analog.right` defaults to engage 0.40 / release 0.30.
- Crossing the forbidden gap, changing target, disabling the control or losing
  input requires neutral before reengagement. Invalid/nonfinite axes are ignored.
- Angular jitter filtering is configured in degrees. Repeated identical backend
  writes are discarded. No timer runs while the stick is idle.
- R3 emits a mute toggle and never overwrites the saved volume.
- The primitive emits `valueRequested`/`muteToggleRequested`; the caller applies
  changes and supplies observed value/mute back. Mouse dragging is supported.
- `theme.knobStrokeWidth` controls the arc thickness through StyleTokens.

### Transport status

The Go daemon now produces the normalized axes and the frontend consumes the
same contract. DconsoleBridge maps sticks through inputconfig, never hardcoded
physical codes:

```json
{"type":"axis","stick":"right","x":0,"y":-1,"device":"xbox"}
{"type":"status","active":true,"connected":false,"grabbed":false}
```

- The daemon normalizes each evdev range around its midpoint, `x`
  right-positive and `y` down-positive, and only sends axes while `EVIOCGRAB`
  is actually held. If capture fails, it broadcasts `grabbed:false` with
  `error:"grab_failed"` and sends no axes, so the knob cannot move while the
  game still receives the same stick.
- `connected:false` (pad unplugged) or `grabbed:false` makes the bridge reset
  InputManager, which clears controller engagement. Re-engagement always needs
  a neutral position first.
- Closing the overlay, socket loss, pad disconnect, a stalled client or daemon
  shutdown releases the grab; the kernel also releases it on process death.
  A pad that reconnects while the overlay is open is re-grabbed automatically.
- `inputconfig.json.analog.right` uses `engageRadius: 0.40` and
  `releaseRadius: 0.30`. The measured resting offset of the test pad's right
  stick is ~0.21, so the previous 0.20 release radius never armed neutral and
  would have emitted a final ~14% angle during spring-back instead of holding
  the volume. Re-measure a unit whose drift exceeds the release radius.

Hardware acceptance was checked with the physical pad: the overlay received
4574 axis samples covering x/y ±1 while a second reader of `/dev/input/event28`
received none, and a PipeWire monitor recorded the focused app volume following
the stick plus R3 muting it without changing the saved volume. Overlay close
released the grab. Physical unplug/replug is only covered by unit tests; the
daemon is still started manually rather than by a user unit.

## Verification and deployment

QtTest covers knob endpoints/neutral/gap/rearming, app grouping, volume/mute
isolation, selected versus active devices, persistence/order of multiple pins,
0/1/2/5/6-card models, stale targets, options focus return and semantic stick/R3
routing. Service and composition tests inject a fake backend and Theme.

```sh
scripts/run-tests.sh fast
```

Actual DMS audio/hotplug and physical-stick acceptance remain manual checks.
New QML files in already cached directories may require `dms restart`, not only
plugin reload. The overlay and Home design are not otherwise changed.
