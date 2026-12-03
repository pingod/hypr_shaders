可与以下任一插件配合使用：

- https://github.com/ManofJELLO/HyprWindowShade
- https://github.com/loqusion/hyprshade

把着色器放到 `~/.config/hypr/shaders` 目录。

**English version: [README.md](README.md)**

> 本文件是完整中文版。
> 本仓库目前包含三部分：原仓库自带的着色器、从 Umbriel 社区集合移植的着色器，
> 以及从 [pingod/LinuxDotFile](https://github.com/pingod/LinuxDotFile) 合并进来的补充集合。

## 仓库目录

| 目录 | 内容 |
|---|---|
| `screen/` | hyprshade 的整屏着色器（`chromaGlitch`、`pixelate`、`wireframe`）。 |
| `window/` | 常驻在窗口内容上的效果。 |
| `transitions/` | 一次性开关窗动画。 |
| `motion/` | 移动、缩放、聚焦、失焦与紧急状态动画。 |
| `layers/` | 图层表面（bar、dock、rofi、面板）的过渡动画。 |
| `border/` | 边框着色器（需要 [HyprWindowShade#9](https://github.com/ManofJELLO/HyprWindowShade/pull/9)）。 |
| `alternatives/` | 相似效果里的落选版本，留作备选。 |
| `extras/` | 随机关窗的 Lua 助手。 |

HyprWindowShade-GUI 扫描 shader 目录时会向下走一层，所以可以把 `shader_dir`
直接指向本仓库；也可以把所有 `.glsl` 平铺复制到 `~/.config/hypr/shaders`。

## 屏幕着色器

只需要 `tex` 和 `time`，两个加载器都能用。

- **screen/chromaGlitch.glsl** — 随机间隔出现 RGB 通道撕裂。
- **screen/pixelate.glsl** — 像素化，附带锐化、伽马与暗角。
- **screen/wireframe.glsl** — 边缘检测，只保留轮廓线。

## 窗口动画着色器

按窗口驱动，读取 HyprWindowShade 提供的 uniform：`progress`、`velocity`、
`surface_size`、`seed`，以及注释里的 `@duration` / `@settle` 指令。
hyprshade 只提供 `time`，所以这些必须用插件。

- **motion/wobble.glsl** — 移动或缩放窗口时的果冻形变，停下后再抖动 0.6 秒；幅度跟随手势速度。
- **motion/state-pulse.glsl** — 聚焦、失焦、紧急状态时的一次性闪光：抬升、下沉与红色浸染。
- **layers/rofi_open.glsl** — 面板放大出现，带逐渐衰减的横向晃动。
- **layers/rofi_close.glsl** — 面板上浮并碎成颗粒消散。

最初的灵感来自：
https://www.reddit.com/r/unixporn/comments/1qrb0v3/oc_i_made_a_glsl_shaderbased_reading_mode_that/
非常酷，也更适合营造舒服的电子墨水感。

## LinuxDotFile 补充集合

这些是从 [pingod/LinuxDotFile](https://github.com/pingod/LinuxDotFile) 收集并合并进来的
补充着色器，不属于 Umbriel 移植。它们同样遵循 `#version 320 es` /
`v_texcoord` / `fragColor` / `tex` 的接口，需要时读取 HyprWindowShade 的 uniform。

### 生命周期与图层动画

由 `progress` 驱动的一次性动画；所有 `close` 着色器在 `progress == 1` 时 alpha 归零。

| 文件 | 时长 | 效果 |
|---|---|---|
| `transitions/open_dissolve.glsl` | 0.42s | 通过块状噪声阈值揭开窗口。 |
| `transitions/close_dissolve.glsl` | 0.36s | 同一噪声阈值反向播放，溶解窗口。 |
| `transitions/open_pixelate.glsl` | 0.34s | 从大像素块开始，逐渐还原成实时画面。 |
| `transitions/close_pixelate.glsl` | 0.30s | 窗口粗化成色块，然后淡出。 |
| `transitions/open_zoom.glsl` | 0.34s | 从 0.92 缩放进入，同时淡入。 |
| `transitions/close_zoom.glsl` | 0.30s | 放大到 1.08，同时淡出。 |
| `layers/layer_fade_open.glsl` | 0.24s | 图层表面（bar、dock、tooltip）的三次缓入淡入。 |
| `layers/layer_fade_close.glsl` | 0.18s | 图层表面的线性淡出。 |

### 常驻与状态着色器

用于长期挂在窗口上，或用快捷键切换。

| 文件 | 效果 |
|---|---|
| `window/inactive_frost.glsl` | 未聚焦窗口轻微模糊并压暗；模糊半径是 `@param`。 |
| `alternatives/focus_glow.glsl` | 窗口获得焦点时短暂亮起暖色边缘光；颜色是 `@color`。 |
| `alternatives/urgent_pulse.glsl` | 紧急窗口的红色脉冲（1.8s）；颜色是 `@color`。 |
| `window/pixelate_privacy.glsl` | 可切换的隐私像素化（`@param` 块大小）。 |
| `window/crt_toggle.glsl` | 可切换的 CRT 观感：扫描线、色差与暗角。 |
| `window/night_warm.glsl` | 可切换的暖色偏移，可调色温与亮度。 |
| `window/fullscreen_vignette.glsl` | 静态暗角，作为可选备件收录（默认不挂载）。 |

### 运动着色器

由手势 uniform 驱动；`@settle` 控制运动停止后的余振。

| 文件 | 余振 | 效果 |
|---|---|---|
| `motion/move_motion.glsl` | 0.22s | 移动窗口时按速度产生拖影。 |
| `motion/resize_wobble.glsl` | 0.18s | 按缩放速度产生晃动。 |
| `motion/workspace_slide.glsl` | 0.20s | 切换工作区时的横向拖影。 |

### exit 动画（移植自 kadaliao/exit）

[kadaliao/exit](https://github.com/kadaliao/exit)（MIT）里 macOS Metal 特效的
GLSL ES 3.20 移植。关窗着色器都处理了快照坐标：Hyprland 的关窗快照覆盖整块显示器，
所以必须通过 `window_rect` 取样，不能直接读 UV。表中的 `@duration` 是实测过的值。

| 文件 | 时长 | 效果 |
|---|---|---|
| `transitions/exit_oldtv.glsl` | 0.62s | 显像管关机：压成亮线，再缩成光点。 |
| `transitions/exit_glitch.glsl` | 0.80s | 数字信号崩坏：撕裂、RGB 分离、噪点。 |
| `transitions/exit_burn.glsl` | 1.25s | 火线烧穿窗口，留下焦边与火星。 |
| `transitions/exit_black_hole.glsl` | 1.15s | 奇点把窗口拧成漩涡吞掉。 |
| `transitions/exit_melt.glsl` | 1.20s | 像蜡一样融化、滴落。 |
| `transitions/exit_vacuum.glsl` | 0.75s | 被吸向一点，旋着缩没。 |
| `transitions/exit_dust.glsl` | 1.35s | 化成灰烬被风吹散。 |
| `transitions/exit_pixel_dissolve.glsl` | 0.95s | 碎成方块像素飘走。 |
| `transitions/exit_shatter.glsl` | 1.05s | 玻璃碎裂，碎片翻滚坠落。 |
| `transitions/exit_confetti.glsl` | 1.40s | 炸成漫天彩色纸屑。 |
| `transitions/exit_sticker_peel.glsl` | 1.05s | 像贴纸一样从一角卷起揭走。 |
| `transitions/exit_ascii.glsl` | 1.35s | 变成荧光绿字符，再从下往上刷掉。 |
| `transitions/exit_glint.glsl` | 0.90s | 开窗：一道光扫过新窗口，边缘亮起。 |
| `transitions/exit_sparkle.glsl` | 0.95s | 开窗：窗口边缘闪起星光与光环。 |
| `transitions/exit_random.glsl` | 0.55s | 兜底版随机关窗，按窗口从 12 个关窗效果里选一个（见下文）。 |

### HyprWindowShade-GUI 示例

取自
[GUI 仓库的 examples](https://github.com/ManofJELLO/HyprWindowShade-GUI/tree/main/examples/shaders)
（MIT）。

| 文件 | 时长 | 效果 |
|---|---|---|
| `alternatives/dissolve_open.glsl` | 0.40s | 块状噪声揭开（和 `open_dissolve` 是不同手感）。 |
| `window/reading_mode.glsl` | — | 常驻的低饱和、纸面感阅读模式。 |
| `transitions/smoke_close.glsl` | 0.45s（`@overlay`） | 烟雾上升，送走窗口。因为带 `@overlay`，实际时钟是 Hyprland 自己的 `windowsOut`（约 0.2s），所以比声明时长短。 |
| `alternatives/wobble_move.glsl` | `@settle` | 移动时的晃动，尾部逐渐衰减。 |

### 随机关窗

`transitions/exit_random.glsl` 把 12 个关窗效果放在同一个文件里，用 `seed` + `window_rect`
选片。这对整段动画是稳定的，但同一窗口在同一位置反复开关时会重复。
要真正做到每次打开都随机，请用
[`extras/random-close.lua`](extras/random-close.lua)：窗口打开时给它补一个具体的
`shader_close` 标签，并避开上一次的选择。它要求默认关窗标签形如
`shader_close_default:<dir>/exit_random.glsl@<秒数>`（HyprWindowShade-GUI 会生成），
并复用这个时长；已有类专属关窗标签的窗口不受影响。把这段 Lua 贴在
`hyprland.lua` 里 GUI 托管块之后即可。

## 相似效果怎么选

不少效果覆盖同一个时机（开窗、关窗、移动、聚焦）。没有两个 `.glsl` 的代码体是完全相同的，
但下面这些家族已经接近到通常只需要留一个。推荐偏向实现更完整、且在 LinuxDotFile 里
逐帧实测过的版本；这不是逐像素的视觉横评。落选版本都放在 `alternatives/`。

| 时机 | 候选 | 推荐 | 理由 |
|---|---|---|---|
| 开窗噪声溶解 | `transitions/open_dissolve.glsl`、`alternatives/dissolve_open.glsl` | `open_dissolve` | 与 `close_dissolve` 成对；`dissolve_open` 多一个柔边参数，可作备选。 |
| CRT 关机 | `transitions/exit_oldtv.glsl`、`alternatives/old-tv_close.glsl` + `alternatives/old-tv_open.glsl` | `exit_oldtv` | 逐帧实测；压成亮线再缩成光点，干净。 |
| 数字故障 | `transitions/exit_glitch.glsl`、`alternatives/glitch_close.glsl` + `alternatives/glitch_open.glsl` | `exit_glitch` | 撕裂与 RGB 分离更丰富。 |
| 玻璃碎裂 | `transitions/exit_shatter.glsl`、`alternatives/shattered-glass_close.glsl` + `alternatives/shattered-glass_open.glsl` | `exit_shatter` | 碎片翻滚更有纵深；另一个是不同裂纹图。 |
| 漩涡/黑洞 | `transitions/exit_black_hole.glsl`、`alternatives/void_close.glsl` + `alternatives/void_open.glsl` | `exit_black_hole` | 旋拧更强；`void` 是紫色漩涡并带开窗半边。 |
| 火焰 | `transitions/exit_burn.glsl`、`alternatives/flame-grilled_close.glsl` + `alternatives/flame-grilled_open.glsl` | `exit_burn` | 焦边与火星；`flame-grilled` 是火焰扫过。 |
| 融化/滴落 | `transitions/exit_melt.glsl`、`alternatives/wet-paint_close.glsl` + `alternatives/wet-paint_open.glsl` | `exit_melt` | 蜡状融化；`wet-paint` 是颜料流。 |
| 揭角/纸张 | `transitions/exit_sticker_peel.glsl`、`alternatives/paper-animation_close.glsl` + `alternatives/paper-animation_open.glsl` | `exit_sticker_peel` | 卷角更明确；`paper-animation` 是纸揉皱。 |
| 爆散 | `transitions/exit_confetti.glsl`、`alternatives/paint-burst_close.glsl` | `exit_confetti` | 粒子更多；`paint-burst` 是干刷颜料。 |
| 消散 | `transitions/exit_dust.glsl`、`transitions/petal-scatter_close.glsl` | 都行 | 灰烬与花瓣材质不同，按喜好选。 |
| 开窗闪光 | `transitions/exit_glint.glsl`、`transitions/exit_sparkle.glsl`、`transitions/magic_open.glsl`、`transitions/petal-gather_open.glsl`、`transitions/crystal-assembly_open.glsl` | `exit_glint`（轻）/ `exit_sparkle`（密） | 材质不同，不算重复。 |
| 移动果冻 | `motion/wobble.glsl`、`alternatives/wobble_move.glsl` | `wobble` | 完整手势模型带尾振；`wobble_move` 是小示例。 |
| 速度拖影 | `motion/move_motion.glsl`、`motion/workspace_slide.glsl` | 两个都留 | 代码几乎相同但槽位不同：全向移动 vs 横向切工作区。 |
| 聚焦/紧急 | `motion/state-pulse.glsl`、`alternatives/focus_glow.glsl`、`alternatives/urgent_pulse.glsl` | `state-pulse` | 一个文件覆盖聚焦、失焦、紧急；另外两个是单一用途。 |
| 未聚焦观感 | `window/inactive_frost.glsl`、`alternatives/focus-desaturation_inactive.glsl`、`alternatives/ink-drain_inactive.glsl`、`motion/ink-fade_inactive.glsl` | `inactive_frost`（常驻）/ `ink-fade_inactive`（一次性） | 槽位不同，可共存。 |
| 常驻 CRT | `alternatives/crt.glsl`、`window/crt_toggle.glsl`、`window/scanlines.glsl` | `crt_toggle` | 扫描线、色差、暗角都可调；`crt` 是固定预设。 |
| 阅读/纸面 | `window/reading_mode.glsl`、`alternatives/adaptive-text-v4.glsl`、`window/parchment.glsl`、`window/parchment-dark.glsl`、`window/paper-content.glsl` | `reading_mode` | 专为阅读做的暖纸压暗；其余偏装饰。 |
| 图层过渡 | `layers/layer_fade_*.glsl`、`layers/panel-glide_*.glsl`、`layers/panel-slide_*.glsl`、`layers/rofi_*.glsl`、`layers/accordion-slam_*.glsl`、`layers/hologram-boot_*.glsl` | `layer_fade`（最简）/ `panel-glide`（最快） | 观感不同，不算重复。 |
| 随机关窗 | `transitions/exit_random.glsl` + `extras/random-close.lua` | 两个配合 | shader 是兜底选片；Lua 助手才是每次打开真随机。 |

## 窗口着色器（移植自 Umbriel）

常驻在窗口内容上的效果。需要 `tex`；带动画时还需要 `time`。

| 文件 | 效果 |
|---|---|
| `alternatives/adaptive-text-v4.glsl` | 实验性的内容自适应对比度处理。 |
| `window/autumn-leaves.glsl` | 窗口内容上飘落秋叶。 |
| `window/beach-surf-overlay.glsl` | 海滩冲浪边框的内半部分，保留向内的装饰。 |
| `window/cartoon-chase-overlay.glsl` | 卡通追逐边框的内半部分，保留向内的装饰。 |
| `alternatives/crt.glsl` | CRT 风格的窗口画面处理。 |
| `window/dappled-light.glsl` | 叶影在窗口内容上摇曳，暖光从缝隙间柔和透下。 |
| `window/diya-glow-overlay.glsl` | 油灯边框的向内一半：小陶灯、彩色闪光与柔和光晕。 |
| `window/faerie-magic-overlay.glsl` | 仙灵魔法边框的内半部分，保留向内的装饰。 |
| `window/fire-tendrils.glsl` | 火舌在窗口上移动。 |
| `window/firelit-clouds.glsl` | 云层缓缓翻涌过窗口。 |
| `window/flap-board.glsl` | 矩形翻片以行进波翻转，露出反色的实时内容。 |
| `window/flowering-vine-overlay.glsl` | 开花藤蔓边框的内半部分，保留向内的装饰。 |
| `window/fractal-flow-overlay.glsl` | 分形流动的向内一半，共享它的坐标、颜色与时钟。 |
| `window/fractal-veil.glsl` | 细小的万花筒玫瑰纹铺满窗口，细节持续运动。 |
| `window/ghostly-tear-overlay.glsl` | 珍珠、薄荷与薰衣草色的薄雾从边缘卷进窗口。 |
| `window/haunted-glass.glsl` | 三只钩爪从内侧压住玻璃，把周围内容压出凹陷。 |
| `window/liquid-glass.glsl` | 扩散的内容、折射斜边与柔和反光。 |
| `window/mercury-sheen.glsl` | 流动的液态金属高光，给内容一层铬色光泽。 |
| `window/neon-bleed-overlay.glsl` | 霓虹渗出边框的内半部分，保留向内的装饰。 |
| `window/painted-glass.glsl` | 层层紫色颜料、斜向排线与零散的青色碎片沿窗口边缘分布。 |
| `window/paper-content.glsl` | 中性白色的皱纸、静态纤维与折痕，作为内容背景。 |
| `window/paper-overlay.glsl` | 纸张边框的内半部分，保留向内的装饰。 |
| `window/parchment-dark.glsl` | 深色羊皮纸效果的窗口处理。 |
| `window/parchment.glsl` | 羊皮纸效果的窗口处理。 |
| `window/pink-purple-clouds.glsl` | 缓慢卷动的粉色与紫色云层。 |
| `window/pink-ribbon-overlay.glsl` | 粉色缎带边框的内半部分，保留向内的装饰。 |
| `window/portal-lava-overlay.glsl` | 传送门熔岩边框的内半部分，保留向内的装饰。 |
| `window/prairie-wind.glsl` | 动画化的草原风效果。 |
| `window/rainbow-overlay.glsl` | 彩虹边框的内半部分，保留向内的装饰。 |
| `window/rainbow-radial.glsl` | 径向彩虹效果的窗口处理。 |
| `window/rainbow-smoke.glsl` | 流动的彩虹烟雾。 |
| `window/rainbow-waves.glsl` | 动画彩虹波浪。 |
| `window/rainfall.glsl` | 窗口画面上落雨。 |
| `window/rgb-border.glsl` | 窗口内容内侧的 RGB 边缘处理。 |
| `window/rgb-shimmer.glsl` | 扫过窗口的移动 RGB 微光。 |
| `window/ripple-drops.glsl` | 雨滴水波扭曲窗口画面。 |
| `window/rolling-clouds.glsl` | 翻滚的云层。 |
| `window/rorschach2.glsl` | 墨迹式的动画处理。 |
| `window/scanlines.glsl` | 细微的横向扫描线。 |
| `window/sentient-circuit-v2.glsl` | 生长、脉动、衰败的电路群落，铜色与花粉色调。 |
| `window/sentient-circuit.glsl` | 蚀刻电路总线、独立节点与感光脉冲。 |
| `window/snowfall.glsl` | 窗口内容上落雪。 |
| `window/somethings-watching-overlay.glsl` | 南瓜游行边框的向内部分：扭曲藤蔓、长出的南瓜灯、眨眼的猫眼与行进的骷髅。 |

## 边框着色器（移植自 Umbriel）

这些效果绘制窗口周围的环，因此需要能把边框当作画布（而不是固定线条）的插件，
见 [HyprWindowShade#9](https://github.com/ManofJELLO/HyprWindowShade/pull/9)。
没有该支持时无法运行。

| 文件 | 环宽 | 内半部分 |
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

环宽是效果绘制的环的宽度（文件注释里的 `// @border`）：应用效果时插件会把它写入
`general:border_size`，移除效果时恢复你原来的值。`// @padding` 会扩大画布但不影响布局，
`// @speed` 用来匹配 Umbriel 自己的时间缩放。

其中有 13 个在仓库根目录附带内半部分：同名的 `-overlay` 文件会在窗口内容上绘制同一效果，
焦点移动时两者一起走。这些 overlay 声明了主题调色板 uniform，让内侧与边框使用相同颜色；
插件从 `~/.config/hypr/shaders/umbriel/palette.txt`（四行 `r g b a`）读取调色板，
主题工具可以实时改写它。

## 开关与运动动画（移植自 Umbriel）

由 `progress` 驱动的一次性动画。所有 `_close` 在 `progress == 1` 时 alpha 归零；
`_move` 跟随手势，`_inactive` 跟随焦点状态。

| 文件 | 效果 |
|---|---|
| `layers/accordion-slam_close.glsl` | 图层表面以压缩带状在炽热橙色前缘后展开。 |
| `layers/accordion-slam_open.glsl` | 图层表面以压缩带状在炽热橙色前缘后展开。 |
| `motion/afterimage_move.glsl` | 三个青绿色残影与褪色的黄铜时钟印记在窗口停稳时归位。 |
| `transitions/beach-surf-animation_close.glsl` | 水与泡沫的窗口显现/消失。 |
| `transitions/beach-surf-animation_open.glsl` | 水与泡沫的窗口显现/消失。 |
| `transitions/blood-in_open.glsl` | 血浪自上而下揭开窗口。 |
| `transitions/blood-out_close.glsl` | 同一道血浪从底部排走。 |
| `transitions/candle-snuff_close.glsl` | 快速变暗淡出，边缘有一点橙转绿的闪烁，只作用于离开的窗口。 |
| `transitions/cells_close.glsl` | 从中心向外描出发光五边形线，把窗口填进格子，再从周边把线收回中心。 |
| `transitions/cells_open.glsl` | 从中心向外描出发光五边形线，把窗口填进格子，再从周边把线收回中心。 |
| `transitions/cloud-puff_close.glsl` | 快速向外翻涌的云团，用于开关窗。 |
| `transitions/cloud-puff_open.glsl` | 快速向外翻涌的云团，用于开关窗。 |
| `transitions/crescent-reveal_open.glsl` | 左下角燃起南瓜火，向右上烧出窗口。 |
| `transitions/crystal-assembly_open.glsl` | 交错的水晶格移动到位，青色与黄铜色接缝在窗口组装完成时消失。 |
| `alternatives/flame-grilled_close.glsl` | 开窗时高耸滚动的火焰向下扫过，留下窗口。 |
| `alternatives/flame-grilled_open.glsl` | 开窗时高耸滚动的火焰向下扫过，留下窗口。 |
| `alternatives/focus-desaturation_inactive.glsl` | 焦点变化时短暂褪色，并附带 20% 的原生未聚焦变暗。 |
| `transitions/fractal-bloom_close.glsl` | 窗口通过镜像万花筒曼陀罗出现与消失。 |
| `transitions/fractal-bloom_open.glsl` | 窗口通过镜像万花筒曼陀罗出现与消失。 |
| `transitions/ghostly-tear-wave_close.glsl` | 从窗口中心附近一条不平整的水平线开始揭开。 |
| `transitions/ghostly-tear-wave_open.glsl` | 从窗口中心附近一条不平整的水平线开始揭开。 |
| `alternatives/glitch_close.glsl` | 通过位移的数字带、交错块与 RGB 分离，让窗口振动着出现。 |
| `alternatives/glitch_open.glsl` | 通过位移的数字带、交错块与 RGB 分离，让窗口振动着出现。 |
| `layers/hologram-boot_close.glsl` | 图层表面以交错的青色条带启动，并带横向故障偏移。 |
| `layers/hologram-boot_open.glsl` | 图层表面以交错的青色条带启动，并带横向故障偏移。 |
| `alternatives/ink-drain_inactive.glsl` | 暗色、去饱和的斜向扫过，只影响正在失去焦点的窗口。 |
| `motion/ink-fade_inactive.glsl` | 笔刷质感的冷色去饱和短暂扫过失焦窗口。 |
| `transitions/kzzzt-close_close.glsl` | 关窗时把窗口自身颜色过驱成荧光并撕成条带，再像保险丝一样爆掉，伴随一次过曝闪光与最亮像素的短暂余晖。 |
| `transitions/kzzzt-open_open.glsl` | 开窗时用一帧过曝的撕裂画面把窗口击出，再通过位移带与荧光辉光抖动进入，边缘电路轨迹闪亮后稳定。 |
| `transitions/magic_close.glsl` | 紫色烟雾中显现窗口，周围漂浮金色四角星。 |
| `transitions/magic_open.glsl` | 紫色烟雾中显现窗口，周围漂浮金色四角星。 |
| `alternatives/old-tv_close.glsl` | 关窗时画面压成水平荧光线，再亮起中心的一次眨眼，停留片刻后熄灭。 |
| `alternatives/old-tv_open.glsl` | 关窗时画面压成水平荧光线，再亮起中心的一次眨眼，停留片刻后熄灭。 |
| `alternatives/paint-burst_close.glsl` | 关窗时碎成斜向干刷颜料岛，带品红与青色边缘。 |
| `layers/panel-glide_close.glsl` | 图层表面出现或消失时的短垂直滑动与淡出。 |
| `layers/panel-glide_open.glsl` | 图层表面出现或消失时的短垂直滑动与淡出。 |
| `layers/panel-slide_close.glsl` | 面板滑到清晰的黄铜揭示条后，条上点缀青色齿。 |
| `layers/panel-slide_open.glsl` | 面板滑到清晰的黄铜揭示条后，条上点缀青色齿。 |
| `alternatives/paper-animation_close.glsl` | 开窗时纸张落下展开，关窗时揉皱并落下。 |
| `alternatives/paper-animation_open.glsl` | 开窗时纸张落下展开，关窗时揉皱并落下。 |
| `transitions/petal-gather_open.glsl` | 一阵奶油、粉色与丁香色的花瓣风，沿出现窗口的边缘聚拢。 |
| `transitions/petal-scatter_close.glsl` | 一阵风把花瓣从后退的窗口边缘剥离，并带过清空后的空间。 |
| `transitions/reveal_close.glsl` | 打包的开关窗揭示动画。 |
| `transitions/reveal_open.glsl` | 打包的开关窗揭示动画。 |
| `alternatives/shattered-glass_close.glsl` | 开窗时重组不规则裂纹图。 |
| `alternatives/shattered-glass_open.glsl` | 开窗时重组不规则裂纹图。 |
| `motion/signal-break_inactive.glsl` | 失焦窗口碎成粗像素、位移条与分离颜色；新聚焦的窗口保持清晰。 |
| `transitions/sky-manipulation_close.glsl` | 弯曲起伏的空间褶皱扫过窗口，关窗时吞没、开窗时展开，带色差折痕与发光应变线。 |
| `transitions/sky-manipulation_open.glsl` | 弯曲起伏的空间褶皱扫过窗口，关窗时吞没、开窗时展开，带色差折痕与发光应变线。 |
| `motion/spooky-move_move.glsl` | 缓慢、深度拉伸的窗口移动，带萦绕的幽灵摇摆，改编自 Wobbly Move。 |
| `motion/squash_move.glsl` | 打包的挤压变形，用于窗口移动。 |
| `transitions/triangle-flaps_close.glsl` | 等边三角形交替上下指向。 |
| `transitions/triangle-flaps_open.glsl` | 等边三角形交替上下指向。 |
| `transitions/vhs_close.glsl` | 通过水平磁带拉伸、滚动跟踪误差、扫描线、噪点与色彩溢出引入窗口。 |
| `transitions/vhs_open.glsl` | 通过水平磁带拉伸、滚动跟踪误差、扫描线、噪点与色彩溢出引入窗口。 |
| `alternatives/void_close.glsl` | 在黑色核心周围长出宽阔的紫色漩涡，释放扭曲的窗口。 |
| `alternatives/void_open.glsl` | 在黑色核心周围长出宽阔的紫色漩涡，释放扭曲的窗口。 |
| `transitions/water-conjure_close.glsl` | 水滴落下、水柱升起、泡沫边框向内填满；关窗时倒放成一滩水。 |
| `transitions/water-conjure_open.glsl` | 水滴落下、水柱升起、泡沫边框向内填满；关窗时倒放成一滩水。 |
| `transitions/water-splash_close.glsl` | 俯视视角的水滴冲击，用于关窗。 |
| `alternatives/wet-paint_close.glsl` | 长而不均匀的颜料流沿窗口流下。 |
| `alternatives/wet-paint_open.glsl` | 长而不均匀的颜料流沿窗口流下。 |
| `transitions/wobbly-lifecycle_close.glsl` | 弹性薄片变形，用于开关窗。 |
| `transitions/wobbly-lifecycle_open.glsl` | 弹性薄片变形，用于开关窗。 |
| `motion/wobbly-move_move.glsl` | 动画移动、缩放与布局变化时的弹性变形。 |

---

## 致谢与许可

Umbriel 部分改编自
[community Umbriel collection](https://github.com/noctalia-dev/community-umbriel-shaders)
的 commit `5f19b06`。Umbriel 有自己的效果 API，每个文件都移植成了本插件期望的接口：
`#version 320 es`、`v_texcoord`、`fragColor`、`tex` 以及插件自己的 uniform。
`umbriel_sample(uv)` 改为 `texture(tex, uv)`；`umbriel_size`、`umbriel_time`、
`umbriel_linear_progress` 分别改为 `surface_size`、`time`、`progress`；
`umbriel_direction` 直接固化进文件（`_open` 为 `+1`，`_close` 为 `-1`）。
这边没有主题调色板，也没有音频，所以依赖调色板的着色器回退到自带颜色，音频类没有收录。
作者与文件对应关系见 `CREDITS.md`，MIT 许可全文见 `LICENSES/`。

补充集合中：

- `exit_*.glsl` 移植自 [kadaliao/exit](https://github.com/kadaliao/exit)（MIT，
  见 `LICENSES/kadaliao-MIT.txt`）。
- `alternatives/dissolve_open.glsl`、`window/reading_mode.glsl`、`transitions/smoke_close.glsl`、`alternatives/wobble_move.glsl`
  来自 [HyprWindowShade-GUI 示例](https://github.com/ManofJELLO/HyprWindowShade-GUI/tree/main/examples/shaders)
  （MIT，见 `LICENSES/HyprWindowShade-GUI-MIT.txt`）。
- 其余新增着色器为 [pingod/LinuxDotFile](https://github.com/pingod/LinuxDotFile)
  编写，按本仓库的 MIT 许可发布。
