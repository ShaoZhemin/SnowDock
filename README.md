# SnowDock

**A thin layer of snow on your macOS Dock.** Transparent, click-through, and always out of the way — with a little rabbit that hops across the snow collecting carrots.

**English** · [简体中文](README.zh-CN.md)

![SnowDock](screenshots/snow-dock.png)

<p align="center">
  <img src="screenshots/rabbit.png" width="720" alt="The rabbit and a carrot">
</p>

## Features

- **Thin snow, icicles, and falling snow.** The snow layer is drawn with Core Graphics; the snowfall runs on the GPU via Core Animation. Idle CPU is roughly 0–0.4%.
- **A little rabbit collecting carrots.** A rounded carrot pops out of the snow, the rabbit hops over one short hop at a time, picks it up, and waits for the next one. Can be disabled in Settings.
- **Dock stays usable.** The overlay is click-through; every mouse event goes to the Dock.
- **Never covers your apps.**
  - Clear desktop → full snow cap + snowfall
  - A regular window covers the area above the Dock → only a thin strip of snow inside the Dock, no snowfall
  - Full-screen app / Dock hidden → the entire snow layer hides
- **Stable when the Dock resizes.** Adding or quitting apps no longer recreates the overlay or reseeds the snow texture. The snow band stretches with the Dock width.
- **Accessibility-aware alignment.** With Accessibility permission it matches the real Dock icon geometry; without it, it estimates from the icon count and offers manual calibration.

## Requirements

- macOS 14 Sonoma or newer
- Universal 2 — Apple Silicon and Intel
- Developed and tested on macOS 26.6 / Apple Silicon

## Install

Download **`SnowDock-0.2.1-beta.dmg`** from the [release page](https://github.com/ShaoZhemin/SnowDock/releases/tag/v0.2.1-beta):

1. Open the DMG and drag `SnowDock.app` into **Applications**.
2. The first time, **right-click → Open** in Applications. SnowDock is a free, non-notarized app, so Gatekeeper will block it once.
3. If macOS says the app is damaged or cannot be verified, run:

   ```bash
   xattr -dr com.apple.quarantine /Applications/SnowDock.app
   ```

   Then right-click → Open again.
4. Grant **Accessibility**:
   - Click "Grant Access…" in the Settings panel, or
   - System Settings → Privacy & Security → Accessibility → enable SnowDock
5. Click the snowflake in the menu bar → **Re-detect Dock**.

> SnowDock is a menu-bar app (`LSUIElement`) and has no Dock icon.  
> If the snowflake is hidden by the notch/menu-bar overflow, **open `SnowDock.app` again** to bring up Settings.

## Usage

Menu bar snowflake:

- Show Snow
- Settings…
- Re-detect Dock
- Accessibility Permission…
- Quit SnowDock

Settings:

| Item | Description |
| --- | --- |
| Snow thickness | 0.78 by default (thin); can go down to 0.35 |
| Snowfall density | 0–100% |
| Wind | Horizontal drift |
| Icicles / Snowfall / Rabbit | Toggles |
| Manual calibration | Horizontal offset and band width when Accessibility is not granted |

## The rabbit

Whenever the full snow surface is visible:

1. A rounded carrot pops up at a random spot on the snow.
2. The rabbit **hops over one small hop at a time** — 26–36 pt per hop, landing and pausing for a moment before the next one.
3. It reaches the carrot, picks it up, and the carrot disappears.
4. After 2.4–4.4 seconds, another carrot pops up somewhere else, and the loop continues.

The rabbit hides together with the snow when a window covers the Dock area or a full-screen app is active. It can be turned off separately in Settings.

## Build from source

Xcode Command Line Tools are enough; there is no Xcode project:

```bash
xcode-select --install

git clone https://github.com/ShaoZhemin/SnowDock.git
cd SnowDock

./build.sh      # produces build/SnowDock.app (arm64 + x86_64)
open build/SnowDock.app

./package.sh    # produces release/SnowDock-0.2.1-beta.dmg and .zip
```

`build.sh` compiles arm64 and x86_64 separately, combines them with `lipo` into a Universal 2 binary, then ad-hoc signs the app. Deployment target: macOS 14.0.

## Project structure

```
SnowDock/
├── Sources/
│   ├── main.swift                   Entry point / preview rendering flags
│   ├── AppDelegate.swift            Menu bar, status item, preferences
│   ├── DockMonitor.swift            Dock geometry (AX + estimate), occlusion/full-screen detection
│   ├── DockLayout.swift             Geometry model
│   ├── OverlayController.swift      Transparent overlay window
│   ├── SnowRenderer.swift           Core Graphics snow / icicles / preview rendering
│   ├── SnowView.swift               View, emitter, rabbit scene scheduling
│   ├── SnowRabbit.swift             Rabbit + carrot drawing and hop state machine
│   ├── SnowConfig.swift             Configuration and persistence
│   ├── SettingsWindowController.swift  Settings panel
│   └── PreviewRenderer.swift        Offline preview rendering
├── Resources/
│   ├── AppIcon.icns
│   └── AppIcon-1024.png
├── screenshots/
├── docs/design/                    Early concept renders
├── Info.plist
├── build.sh
├── package.sh
├── 安装说明.txt
├── LICENSE
└── README.md / README.zh-CN.md
```

## How it works

- The overlay is a borderless, transparent `NSWindow` (`ignoresMouseEvents`, `.canJoinAllSpaces`) at level 21, above the Dock.
- Dock geometry comes from the Accessibility API when available; otherwise it is estimated from the screen's `visibleFrame` and the number of icons.
- Occlusion is detected with `CGWindowListCopyWindowInfo`. If a window enters the area above the Dock, the overlay switches to the compact strip; if the Dock window itself is hidden (full-screen), the whole layer hides.
- The snow layer is cached as a 2× bitmap. Dock width changes only redraw the shape; the texture uses a fixed seed and normalized coordinates, so resizing does not reseed it.
- The `CAEmitterLayer` is recreated when the overlay reappears or leaves compact mode, preventing Core Animation from “catching up” and dumping a burst of snow.
- The rabbit and carrot are 2× `NSImage`s drawn with Core Graphics on their own `CALayer`s. Each hop is a short `CAKeyframeAnimation`; the rabbit lands and pauses for 0.07–0.14 s before the next one.

## Known limitations (beta)

- **Bottom Dock only.** A Dock on the left/right side is reported as unsupported.
- **Dock magnification** can push magnified icons over the snow layer.
- **Window occlusion** degrades to a thin strip inside the Dock by design, so no snow is ever drawn over a window.
- **Multi-display / side Dock** scenarios are not fully covered.
- Not signed with a Developer ID and not notarized; the first launch needs right-click → Open.
- Rebuilding changes the ad-hoc signature; Accessibility permission may need to be re-enabled.

## Changelog

- **0.2.1** — One-piece rabbit silhouette, smaller; rounder carrot, same size as the rabbit; step-by-step hops.
- **0.2.0** — Rabbit collecting carrots on the snow; “Rabbit” toggle in Settings.
- **0.1.4** — Lowered the snowfall band (180 → 120 pt); fixed the density slider.
- **0.1.3** — Fixed the “snow burst” when returning from full-screen/compact mode.
- **0.1.2** — No reset when Dock icons are added/removed; snow no longer covers windows/full-screen apps.
- **0.1.1** — Thinner snow.
- **0.1.0** — Initial release.

## Design

Early concept renders live in `docs/design/` (`snowdock-concept.html` and the PNGs).

## License

[MIT](LICENSE) © 2026 Shao Zhemin
