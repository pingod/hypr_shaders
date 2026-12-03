Can be used with
https://github.com/ManofJELLO/HyprWindowShade
or
https://github.com/loqusion/hyprshade
place them in your ~/.config/hypr/shaders location.

**中文版 / Chinese translation: [README.zh-CN.md](README.zh-CN.md)**

## Repository layout

| Folder | Contents |
|---|---|
| `screen/` | Whole-screen shaders for hyprshade (`chromaGlitch`, `pixelate`, `wireframe`). |
| `window/` | Persistent window-content effects. |
| `transitions/` | One-shot open and close animations. |
| `motion/` | Move, resize, focus, unfocus and urgency animations. |
| `layers/` | Layer-shell transitions (bar, dock, rofi, panels). |
| `border/` | Border shaders (need [HyprWindowShade#9](https://github.com/ManofJELLO/HyprWindowShade/pull/9)). |
| `alternatives/` | Runners-up from the similarity list, kept for reference. |
| `extras/` | The random-close Lua helper. |

HyprWindowShade-GUI scans the shader folder one level deep, so `shader_dir` can
point at this repository as-is, or you can copy the `.glsl` files flat into
`~/.config/hypr/shaders`.

## Screen shaders

These only need `tex` and `time`, so they work with either loader.

- **screen/chromaGlitch.glsl** — occasional RGB channel tearing on a random interval.
- **screen/pixelate.glsl** — pixelation with a sharpening pass, gamma and vignette.
- **screen/wireframe.glsl** — edge detection, everything but the outlines dropped.

## Window animation shaders

These are driven per window and read uniforms that HyprWindowShade provides —
`progress`, `velocity`, `surface_size`, `seed`, and the `@duration` / `@settle`
directives in the comments. hyprshade only supplies `time`, so these need the
plugin.

- **motion/wobble.glsl** — jelly deformation while a window is moved or resized, jiggling for 0.6s after it stops. Amplitude follows the gesture speed.
- **motion/state-pulse.glsl** — one-shot flash on focus, unfocus and urgent. Lift, dip and a red wash.
- **layers/rofi_open.glsl** — panel scales up with a decaying sideways wobble.
- **layers/rofi_close.glsl** — panel drifts up and dissolves into grains.

All this was inspired by:
https://www.reddit.com/r/unixporn/comments/1qrb0v3/oc_i_made_a_glsl_shaderbased_reading_mode_that/
Very cool and much more functional shader for nice eink vibe.

## LinuxDotFile collection

Additional shaders collected in
[pingod/LinuxDotFile](https://github.com/pingod/LinuxDotFile), merged into this
repository so the whole set lives in one place. They follow the same
`#version 320 es` / `v_texcoord` / `fragColor` / `tex` contract and use the
HyprWindowShade uniforms where needed. A complete Chinese translation is in
[README.zh-CN.md](README.zh-CN.md).

### Lifecycle and layer animations

One-shot shaders driven by `progress`; every `close` shader reaches alpha 0 at
`progress == 1`.

| File | Duration | What it does |
|---|---|---|
| `transitions/open_dissolve.glsl` | 0.42s | Reveals the window through a blocky noise threshold. |
| `transitions/close_dissolve.glsl` | 0.36s | The same noise threshold in reverse, dissolving the window. |
| `transitions/open_pixelate.glsl` | 0.34s | Starts as large pixel blocks and resolves to the live image. |
| `transitions/close_pixelate.glsl` | 0.30s | Coarsens the window into blocks, then fades them out. |
| `transitions/open_zoom.glsl` | 0.34s | Scales up from 0.92 while fading in. |
| `transitions/close_zoom.glsl` | 0.30s | Scales to 1.08 while fading out. |
| `layers/layer_fade_open.glsl` | 0.24s | Cubic ease-in fade for layer surfaces (bar, dock, tooltips). |
| `layers/layer_fade_close.glsl` | 0.18s | Linear fade-out for layer surfaces. |

### Persistent and state shaders

These are meant to stay on a window (or be toggled with a key).

| File | What it does |
|---|---|
| `window/inactive_frost.glsl` | Slight blur and dim on unfocused windows; blur radius is a `@param`. |
| `alternatives/focus_glow.glsl` | Brief warm edge glow when a window gains focus; colour is a `@color`. |
| `alternatives/urgent_pulse.glsl` | Red pulse for an urgent window (1.8s); colour is a `@color`. |
| `window/pixelate_privacy.glsl` | Toggleable privacy pixelation (`@param` block size). |
| `window/crt_toggle.glsl` | Toggleable CRT look: scanlines, chromatic aberration and vignette. |
| `window/night_warm.glsl` | Toggleable warm colour shift with adjustable warmth and brightness. |
| `window/fullscreen_vignette.glsl` | Static vignette, included as an optional extra (not wired by default). |

### Motion shaders

Driven by the gesture uniforms; `@settle` controls the tail after motion stops.

| File | Settle | What it does |
|---|---|---|
| `motion/move_motion.glsl` | 0.22s | Velocity-based smear while a window is moved. |
| `motion/resize_wobble.glsl` | 0.18s | Wobble driven by the resize velocity. |
| `motion/workspace_slide.glsl` | 0.20s | Horizontal smear while changing workspaces. |

### Exit animations (ported from kadaliao/exit)

GLSL ES 3.20 ports of the macOS Metal effects in
[kadaliao/exit](https://github.com/kadaliao/exit) (MIT). The close shaders are
snapshot-aware: they sample through `window_rect` instead of raw UVs, because
Hyprland's close snapshot spans the whole monitor. Each `@duration` is the
tested value.

| File | Duration | What it does |
|---|---|---|
| `transitions/exit_oldtv.glsl` | 0.62s | CRT power-off: collapse to a bright line, then a dot. |
| `transitions/exit_glitch.glsl` | 0.80s | Digital signal corruption: tearing, RGB split, noise. |
| `transitions/exit_burn.glsl` | 1.25s | A fire line burns through, leaving charred edges and sparks. |
| `transitions/exit_black_hole.glsl` | 1.15s | A singularity twists the window into a vortex. |
| `transitions/exit_melt.glsl` | 1.20s | Wax-like melt and drip. |
| `transitions/exit_vacuum.glsl` | 0.75s | Sucked into a point and spun away. |
| `transitions/exit_dust.glsl` | 1.35s | Crumbles into ash and blows away. |
| `transitions/exit_pixel_dissolve.glsl` | 0.95s | Breaks into blocky pixels that drift off. |
| `transitions/exit_shatter.glsl` | 1.05s | Glass shatters and the shards tumble away. |
| `transitions/exit_confetti.glsl` | 1.40s | Bursts into coloured confetti. |
| `transitions/exit_sticker_peel.glsl` | 1.05s | Peels away from a corner like a sticker. |
| `transitions/exit_ascii.glsl` | 1.35s | Turns into phosphor-green characters and is wiped bottom-up. |
| `transitions/exit_glint.glsl` | 0.90s | Open: a light sweep crosses the new window and lights its edges. |
| `transitions/exit_sparkle.glsl` | 0.95s | Open: star sparkles and a halo along the window edges. |
| `transitions/exit_random.glsl` | 0.55s | Fallback random close; picks one of the 12 close effects per window (see below). |

### Examples from HyprWindowShade-GUI

Taken from the
[GUI examples](https://github.com/ManofJELLO/HyprWindowShade-GUI/tree/main/examples/shaders)
(MIT).

| File | Duration | What it does |
|---|---|---|
| `alternatives/dissolve_open.glsl` | 0.40s | Blocky noise reveal (a different flavour from `open_dissolve`). |
| `window/reading_mode.glsl` | — | Persistent low-saturation, paper-like reading treatment. |
| `transitions/smoke_close.glsl` | 0.45s (`@overlay`) | Smoke rises as the window leaves. Because of `@overlay`, the clock is Hyprland's own `windowsOut` (about 0.2s), so the effect is shorter than the declared duration. |
| `alternatives/wobble_move.glsl` | `@settle` | Movement wobble with a decaying tail. |

### Random close

`transitions/exit_random.glsl` contains all 12 close effects in one file and picks one from
`seed` + `window_rect`, which is stable for the whole animation but can repeat
for the same window at the same position. For true per-open randomness use
[`extras/random-close.lua`](extras/random-close.lua): when a window opens it
adds a concrete `shader_close` tag, avoiding the previous pick. It requires a
default close tag of the form
`shader_close_default:<dir>/exit_random.glsl@<seconds>` (HyprWindowShade-GUI
writes this) and reuses that duration; windows with a class-specific close tag
are left alone. Paste it after the GUI-managed block in `hyprland.lua`.

## Similar effects: which to pick

Many effects cover the same moment (open, close, move, focus). No two `.glsl`
bodies are exact duplicates, but these families are close enough that one is
usually enough. The picks favour the more complete implementation and the
effects tested frame by frame in the LinuxDotFile set; this is not a
pixel-by-pixel visual shoot-out. Effects that were not picked are kept in
`alternatives/`.

| Moment | Candidates | Pick | Why |
|---|---|---|---|
| Open dissolve | `transitions/open_dissolve.glsl`, `alternatives/dissolve_open.glsl` | `open_dissolve` | Pairs with `close_dissolve`; `dissolve_open` adds a softness knob as an alternative. |
| CRT power-off | `transitions/exit_oldtv.glsl`, `alternatives/old-tv_close.glsl` + `alternatives/old-tv_open.glsl` | `exit_oldtv` | Verified frame by frame; clean line-to-dot collapse. |
| Digital glitch | `transitions/exit_glitch.glsl`, `alternatives/glitch_close.glsl` + `alternatives/glitch_open.glsl` | `exit_glitch` | Richer tearing and RGB separation. |
| Shatter | `transitions/exit_shatter.glsl`, `alternatives/shattered-glass_close.glsl` + `alternatives/shattered-glass_open.glsl` | `exit_shatter` | Shards tumble with more depth; the other is a different fracture map. |
| Vortex | `transitions/exit_black_hole.glsl`, `alternatives/void_close.glsl` + `alternatives/void_open.glsl` | `exit_black_hole` | Stronger twist; `void` is a violet vortex with an open half. |
| Fire | `transitions/exit_burn.glsl`, `alternatives/flame-grilled_close.glsl` + `alternatives/flame-grilled_open.glsl` | `exit_burn` | Charred edges and sparks; `flame-grilled` sweeps flames. |
| Melt / drip | `transitions/exit_melt.glsl`, `alternatives/wet-paint_close.glsl` + `alternatives/wet-paint_open.glsl` | `exit_melt` | Wax-like melt; `wet-paint` is paint streams. |
| Peel / paper | `transitions/exit_sticker_peel.glsl`, `alternatives/paper-animation_close.glsl` + `alternatives/paper-animation_open.glsl` | `exit_sticker_peel` | Clearer curled corner; `paper-animation` scrunches a sheet. |
| Burst | `transitions/exit_confetti.glsl`, `alternatives/paint-burst_close.glsl` | `exit_confetti` | More particles; `paint-burst` is dry-brush pigment. |
| Dissipate | `transitions/exit_dust.glsl`, `transitions/petal-scatter_close.glsl` | either | Ash versus petals — different material, pick by taste. |
| Open sparkle | `transitions/exit_glint.glsl`, `transitions/exit_sparkle.glsl`, `transitions/magic_open.glsl`, `transitions/petal-gather_open.glsl`, `transitions/crystal-assembly_open.glsl` | `exit_glint` (light) / `exit_sparkle` (dense) | Different materials; not duplicates. |
| Move wobble | `motion/wobble.glsl`, `alternatives/wobble_move.glsl` | `wobble` | Full gesture model with settle; `wobble_move` is a small example. |
| Velocity smear | `motion/move_motion.glsl`, `motion/workspace_slide.glsl` | both | Nearly the same code with different slots: omni-directional move versus horizontal workspace switch. |
| Focus / urgency | `motion/state-pulse.glsl`, `alternatives/focus_glow.glsl`, `alternatives/urgent_pulse.glsl` | `state-pulse` | One file covers focus, unfocus and urgent; the others are single-purpose. |
| Unfocused look | `window/inactive_frost.glsl`, `alternatives/focus-desaturation_inactive.glsl`, `alternatives/ink-drain_inactive.glsl`, `motion/ink-fade_inactive.glsl` | `inactive_frost` (persistent) / `ink-fade_inactive` (one-shot) | Different slots, can coexist. |
| Persistent CRT | `alternatives/crt.glsl`, `window/crt_toggle.glsl`, `window/scanlines.glsl` | `crt_toggle` | Adjustable scanlines, aberration and vignette; `crt` is a fixed preset. |
| Reading / paper | `window/reading_mode.glsl`, `alternatives/adaptive-text-v4.glsl`, `window/parchment.glsl`, `window/parchment-dark.glsl`, `window/paper-content.glsl` | `reading_mode` | Purpose-built warm paper dim; the rest are decorative. |
| Layer transitions | `layers/layer_fade_*.glsl`, `layers/panel-glide_*.glsl`, `layers/panel-slide_*.glsl`, `layers/rofi_*.glsl`, `layers/accordion-slam_*.glsl`, `layers/hologram-boot_*.glsl` | `layer_fade` (minimal) / `panel-glide` (quick) | Different looks, not duplicates. |
| Random close | `transitions/exit_random.glsl` + `extras/random-close.lua` | both | The shader is the fallback selector; the Lua helper gives true per-open randomness. |

## Window shaders (ported from Umbriel)

Permanent effects over the window content. They need `tex`, plus `time` when animated.

| File | What it does |
|---|---|
| `alternatives/adaptive-text-v4.glsl` | An experimental content-adaptive contrast treatment. |
| `window/autumn-leaves.glsl` | Animated autumn leaves over window content. |
| `window/beach-surf-overlay.glsl` | The inner-window half of the beach-surf border effect; keeps inward decoration visible. |
| `window/cartoon-chase-overlay.glsl` | The inner-window half of the cartoon-chase border effect; keeps inward decoration visible. |
| `alternatives/crt.glsl` | A CRT-style treatment of the window image. |
| `window/dappled-light.glsl` | Faint leaf shadows sway across window content, with soft warm light filtering through the gaps. |
| `window/diya-glow-overlay.glsl` | The inward half of the Diya Lights border: small terracotta lamps and multicoloured sparkling lights, plus their soft glow. |
| `window/faerie-magic-overlay.glsl` | The inner-window half of the faerie-magic border effect; keeps inward decoration visible. |
| `window/fire-tendrils.glsl` | Moving fire tendrils over the window. |
| `window/firelit-clouds.glsl` | Gentle cloud banks billow across the window. |
| `window/flap-board.glsl` | Rectangular flaps turn in travelling waves, revealing inverted live content. |
| `window/flowering-vine-overlay.glsl` | The inner-window half of the flowering-vine border effect; keeps inward decoration visible. |
| `window/fractal-flow-overlay.glsl` | The inward half of Fractal Flow, sharing its coordinates, colours and clock. |
| `window/fractal-veil.glsl` | Small kaleidoscopic rosettes fill the window with fine moving detail. |
| `window/ghostly-tear-overlay.glsl` | Shallow pearl, mint and lavender wisps curl into the window from its edges. |
| `window/haunted-glass.glsl` | Three hooked talons press against the inside of the pane, denting the window content around their tips. |
| `window/liquid-glass.glsl` | Diffused content with a refractive bevel and soft reflection. |
| `window/mercury-sheen.glsl` | Flowing liquid-metal highlights give the content a chrome sheen. |
| `window/neon-bleed-overlay.glsl` | The inner-window half of the neon-bleed border effect; keeps inward decoration visible. |
| `window/painted-glass.glsl` | Layered violet pigment, diagonal hatching and scattered cyan facets sit along window edges. |
| `window/paper-content.glsl` | Neutral white crumpled stationery, with static fibres and folds behind the content. |
| `window/paper-overlay.glsl` | The inner-window half of the paper border effect; keeps inward decoration visible. |
| `window/parchment-dark.glsl` | A dark parchment treatment of window content. |
| `window/parchment.glsl` | A parchment treatment of window content. |
| `window/pink-purple-clouds.glsl` | Slow curling pink and purple billows over window content. |
| `window/pink-ribbon-overlay.glsl` | The inner-window half of the pink-ribbon border effect; keeps inward decoration visible. |
| `window/portal-lava-overlay.glsl` | The inner-window half of the portal-lava border effect; keeps inward decoration visible. |
| `window/prairie-wind.glsl` | An animated prairie-wind treatment of the window image. |
| `window/rainbow-overlay.glsl` | The inner-window half of the rainbow border effect; keeps inward decoration visible. |
| `window/rainbow-radial.glsl` | A radial rainbow treatment of the window image. |
| `window/rainbow-smoke.glsl` | Flowing rainbow smoke over window content. |
| `window/rainbow-waves.glsl` | Animated rainbow waves over window content. |
| `window/rainfall.glsl` | Rain falling over the window image. |
| `window/rgb-border.glsl` | An RGB-coloured edge treatment inside the window content. |
| `window/rgb-shimmer.glsl` | A shifting RGB shimmer across the window. |
| `window/ripple-drops.glsl` | Animated drop ripples distort the window image. |
| `window/rolling-clouds.glsl` | Rolling clouds over window content. |
| `window/rorschach2.glsl` | An animated inkblot-like treatment of the window image. |
| `window/scanlines.glsl` | Subtle horizontal scanlines over window content. |
| `window/sentient-circuit-v2.glsl` | Growing, pulsing, and decaying circuit colonies in copper and pollen tones. |
| `window/sentient-circuit.glsl` | Etched circuit buses, independent junctions, and light-reactive pulses. |
| `window/snowfall.glsl` | Snow falling over window content. |
| `window/somethings-watching-overlay.glsl` | The inward portion of the Pumpkin Parade border: twisting vines, growing jack-o’-lanterns, blinking cat eyes and marching skeletons. |

## Border shaders (ported from Umbriel)

These paint the ring that surrounds the window, so they need a plugin that
draws the border as a canvas instead of a fixed line — see
[HyprWindowShade#9](https://github.com/ManofJELLO/HyprWindowShade/pull/9).
Without that support they cannot run here.

| File | Band | Inner half |
|---|---|---|
| `border/accent-pulse.glsl` | 6px | — |
| `border/arcane-hextech-filament.glsl` | 6px | — |
| `border/beach-surf.glsl` | 6px | `window/beach-surf-overlay.glsl` |
| `border/cartoon-chase.glsl` | 6px | `window/cartoon-chase-overlay.glsl` |
| `border/diya-lights.glsl` | 6px | `window/diya-glow-overlay.glsl` |
| `border/dual-orbit.glsl` | 3px | — |
| `border/faerie-magic.glsl` | 6px | `window/faerie-magic-overlay.glsl` |
| `border/flowering-vine.glsl` | 6px | `window/flowering-vine-overlay.glsl` |
| `border/flowing-water.glsl` | 6px | — |
| `border/fractal-flow.glsl` | 6px | `window/fractal-flow-overlay.glsl` |
| `border/fuse.glsl` | 12px | — |
| `border/ghostly-tear-border.glsl` | 6px | `window/ghostly-tear-overlay.glsl` |
| `border/heartbeat.glsl` | 6px | — |
| `border/lightning.glsl` | 11px | — |
| `border/neon-bleed.glsl` | 6px | `window/neon-bleed-overlay.glsl` |
| `border/paper.glsl` | 6px | `window/paper-overlay.glsl` |
| `border/pink-ribbon.glsl` | 6px | `window/pink-ribbon-overlay.glsl` |
| `border/portal-lava.glsl` | 12px | `window/portal-lava-overlay.glsl` |
| `border/pulse.glsl` | 6px | — |
| `border/rainbow.glsl` | 3px | `window/rainbow-overlay.glsl` |
| `border/sentient-runner.glsl` | 6px | — |
| `border/sentient-spark.glsl` | 6px | — |
| `border/somethings-watching.glsl` | 6px | `window/somethings-watching-overlay.glsl` |

The band is how wide the ring the effect paints is (`// @border` in the
file's comments): the plugin applies it to `general:border_size` when the
effect is applied and restores your value when it is removed. `// @padding`
grows the canvas without touching the layout, and `// @speed` matches
Umbriel's own time scaling.

Thirteen of them ship an inner half in the repository root: the
`-overlay` file of the same name paints the same effect over the window's
content, and the two travel together when the focus moves. Those overlays
declare the theme palette uniforms so the inside and the rim paint with the
same colours; the plugin reads that palette from
`~/.config/hypr/shaders/umbriel/palette.txt` (four lines of `r g b a`), so a
theme tool can rewrite it live.

## Open, close and motion animations (ported from Umbriel)

One-shot animations driven by `progress`. Every `_close` reaches alpha 0 at
`progress == 1`; `_move` follows the gesture and `_inactive` the focus state.

| File | What it does |
|---|---|
| `layers/accordion-slam_close.glsl` | Layer surfaces unfold in compressed bands behind a hot orange leading edge. |
| `layers/accordion-slam_open.glsl` | Layer surfaces unfold in compressed bands behind a hot orange leading edge. |
| `motion/afterimage_move.glsl` | Three cyan-green spatial echoes and a fading brass clock seal resolve as a window settles. |
| `transitions/beach-surf-animation_close.glsl` | A water-and-foam window reveal and disappearance. |
| `transitions/beach-surf-animation_open.glsl` | A water-and-foam window reveal and disappearance. |
| `transitions/blood-in_open.glsl` | Wave of blood reveals the window top to bottom. |
| `transitions/blood-out_close.glsl` | Drains out the bottom with same wave as Blood In. |
| `transitions/candle-snuff_close.glsl` | A quick dim and fade with a small orange-to-green edge flicker, confined to the departing window. |
| `transitions/cells_close.glsl` | Opening traces glowing pentagonal lines outward from the centre, fills the cells with the window, then withdraws the lines from the perimeter back to the centre. |
| `transitions/cells_open.glsl` | Opening traces glowing pentagonal lines outward from the centre, fills the cells with the window, then withdraws the lines from the perimeter back to the centre. |
| `transitions/cloud-puff_close.glsl` | A quick, outward-billowing cloud puff for window opening and closing. |
| `transitions/cloud-puff_open.glsl` | A quick, outward-billowing cloud puff for window opening and closing. |
| `transitions/crescent-reveal_open.glsl` | Pumpkin fire ignites at the bottom-left and burns the window into existence toward the top-right. |
| `transitions/crystal-assembly_open.glsl` | Staggered crystal cells travel into place, with cyan and brass seams that vanish as the window assembles. |
| `alternatives/flame-grilled_close.glsl` | Opening sweeps tall, rolling flames downward and leaves the window behind. |
| `alternatives/flame-grilled_open.glsl` | Opening sweeps tall, rolling flames downward and leaves the window behind. |
| `alternatives/focus-desaturation_inactive.glsl` | A brief loss of colour during focus changes, with 20% native unfocused dimming. |
| `transitions/fractal-bloom_close.glsl` | Windows appear and disappear through a mirrored kaleidoscope mandala. |
| `transitions/fractal-bloom_open.glsl` | Windows appear and disappear through a mirrored kaleidoscope mandala. |
| `transitions/ghostly-tear-wave_close.glsl` | Opening begins along an uneven horizontal line near the window's centre. |
| `transitions/ghostly-tear-wave_open.glsl` | Opening begins along an uneven horizontal line near the window's centre. |
| `alternatives/glitch_close.glsl` | Opening vibrates the window into existence through displaced digital bands, staggered blocks, and RGB separation. |
| `alternatives/glitch_open.glsl` | Opening vibrates the window into existence through displaced digital bands, staggered blocks, and RGB separation. |
| `layers/hologram-boot_close.glsl` | Layer surfaces boot in staggered cyan strips with horizontal glitch offsets. |
| `layers/hologram-boot_open.glsl` | Layer surfaces boot in staggered cyan strips with horizontal glitch offsets. |
| `alternatives/ink-drain_inactive.glsl` | A dark desaturating diagonal sweep affects only the window losing focus. |
| `motion/ink-fade_inactive.glsl` | A brush-textured cool desaturation briefly passes across the window losing focus. |
| `transitions/kzzzt-close_close.glsl` | Closing overdrives the window's own colours into phosphor and tears it into bands, then blows it out like a fuse, with one overexposed pop and a short fading afterglow of its brightest pixels. |
| `transitions/kzzzt-open_open.glsl` | Opening strikes the window into being with one overexposed, torn frame, then it stutters in through displaced bands and phosphor bloom while circuit traces flare at its edges and settle. |
| `transitions/magic_close.glsl` | Opening reveals the window from a violet puff surrounded by drifting golden four-point sparkles. |
| `transitions/magic_open.glsl` | Opening reveals the window from a violet puff surrounded by drifting golden four-point sparkles. |
| `alternatives/old-tv_close.glsl` | Closing collapses the picture into a horizontal phosphor line, then a brighter central blink that lingers before winking out. |
| `alternatives/old-tv_open.glsl` | Closing collapses the picture into a horizontal phosphor line, then a brighter central blink that lingers before winking out. |
| `alternatives/paint-burst_close.glsl` | A closing window breaks into diagonal dry-brush pigment islands with magenta and cyan edges. |
| `layers/panel-glide_close.glsl` | A short vertical glide and fade for layer-shell surfaces as they appear or disappear. |
| `layers/panel-glide_open.glsl` | A short vertical glide and fade for layer-shell surfaces as they appear or disappear. |
| `layers/panel-slide_close.glsl` | Panels slide behind a crisp brass reveal bar punctuated by cyan teeth. |
| `layers/panel-slide_open.glsl` | Panels slide behind a crisp brass reveal bar punctuated by cyan teeth. |
| `alternatives/paper-animation_close.glsl` | A sheet falls and unfurls on opening, then scrunches and falls away on closing. |
| `alternatives/paper-animation_open.glsl` | A sheet falls and unfurls on opening, then scrunches and falls away on closing. |
| `transitions/petal-gather_open.glsl` | A curling breeze of cream, pink and lilac petals gathers along the edge of an appearing window. |
| `transitions/petal-scatter_close.glsl` | A gust peels petals away from a receding window edge and carries them through the cleared space. |
| `transitions/reveal_close.glsl` | A bundled opening and closing reveal animation. |
| `transitions/reveal_open.glsl` | A bundled opening and closing reveal animation. |
| `alternatives/shattered-glass_close.glsl` | Opening reassembles an irregular fracture map. |
| `alternatives/shattered-glass_open.glsl` | Opening reassembles an irregular fracture map. |
| `motion/signal-break_inactive.glsl` | The window losing focus fractures into coarse pixels, displaced strips and split colour; the incoming window stays clear. |
| `transitions/sky-manipulation_close.glsl` | A bowed, rippling fold of space sweeps across the window, swallowing it on close and unfolding it on open, with a chromatic crease and glowing strain lines. |
| `transitions/sky-manipulation_open.glsl` | A bowed, rippling fold of space sweeps across the window, swallowing it on close and unfolding it on open, with a chromatic crease and glowing strain lines. |
| `motion/spooky-move_move.glsl` | Slow, deeply stretching window movement with a lingering ghostly sway, adapted from Wobbly Move. |
| `motion/squash_move.glsl` | A bundled squash deformation for window movement. |
| `transitions/triangle-flaps_close.glsl` | Equilateral triangles point alternately up and down. |
| `transitions/triangle-flaps_open.glsl` | Equilateral triangles point alternately up and down. |
| `transitions/vhs_close.glsl` | Opening introduces the window through horizontal tape stretch, rolling tracking errors, scanlines, noise, and colour bleed. |
| `transitions/vhs_open.glsl` | Opening introduces the window through horizontal tape stretch, rolling tracking errors, scanlines, noise, and colour bleed. |
| `alternatives/void_close.glsl` | Opening grows a broad violet vortex around a black core and releases the twisting window. |
| `alternatives/void_open.glsl` | Opening grows a broad violet vortex around a black core and releases the twisting window. |
| `transitions/water-conjure_close.glsl` | A drop lands, a water column rises, and a foamy frame fills inward; closing reverses into a puddle. |
| `transitions/water-conjure_open.glsl` | A drop lands, a water column rises, and a foamy frame fills inward; closing reverses into a puddle. |
| `transitions/water-splash_close.glsl` | A water-drop impact seen from above, intended for closing windows. |
| `alternatives/wet-paint_close.glsl` | Opening pours long, uneven paint streams down the window. |
| `alternatives/wet-paint_open.glsl` | Opening pours long, uneven paint streams down the window. |
| `transitions/wobbly-lifecycle_close.glsl` | Elastic-sheet deformation for opening and closing windows. |
| `transitions/wobbly-lifecycle_open.glsl` | Elastic-sheet deformation for opening and closing windows. |
| `motion/wobbly-move_move.glsl` | Elastic deformation during animated moves, resizes, and layout changes. |

---

## Credits and licence

These shaders are adapted from the
[community Umbriel collection](https://github.com/noctalia-dev/community-umbriel-shaders)
at commit `5f19b06`. Umbriel uses its own effect API, so each file was ported to
the interface this plugin expects: `#version 320 es`, `v_texcoord`, `fragColor`,
`tex`, and the plugin's own uniforms. `umbriel_sample(uv)` became
`texture(tex, uv)`; `umbriel_size`, `umbriel_time` and `umbriel_linear_progress`
became `surface_size`, `time` and `progress`; `umbriel_direction` is baked into
each file as `+1` for `_open` and `-1` for `_close`. There is no theme palette
or audio on this side, so palette-driven shaders fall back to their own colours
and the audio ones were left out. See `CREDITS.md` for authors, and `LICENSES/`
for the MIT notices.

For the LinuxDotFile additions:

- `exit_*.glsl` are ported from [kadaliao/exit](https://github.com/kadaliao/exit)
  (MIT, see `LICENSES/kadaliao-MIT.txt`).
- `alternatives/dissolve_open.glsl`, `window/reading_mode.glsl`, `transitions/smoke_close.glsl` and
  `alternatives/wobble_move.glsl` come from the
  [HyprWindowShade-GUI examples](https://github.com/ManofJELLO/HyprWindowShade-GUI/tree/main/examples/shaders)
  (MIT, see `LICENSES/HyprWindowShade-GUI-MIT.txt`).
- The remaining added shaders were written for
  [pingod/LinuxDotFile](https://github.com/pingod/LinuxDotFile) and are released
  under this repository's MIT licence.
