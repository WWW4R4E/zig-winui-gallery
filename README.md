# zig-winui-gallery

> A WinUI 3 controls gallery written in **pure Zig** — no XAML markup, no XAML compiler.
> The UI is a declarative `View` tree driven by a reconciler; controls are created at
> runtime by WinRT activation factories. This is the fourth repo of the zig-winrt split.

## Dependency chain

```
zig-winui-gallery  →  zig-winui-reactor (MVU)  →  zig-winui (WinUI projection)  →  zig-winrt (COM primitives + generators)
```

- **zig-winrt** — generic WinRT/COM primitives + projection generators, zero manifests,
  zero generated artifacts.
- **zig-winui** — the sole owner of the WinUI projection: projection manifests and
  generated bindings, split by namespace, pinned to WinAppSDK 2.6.5.0. No MVU layer.
- **zig-winui-reactor** — MVU only: `View`/reconciler/adapter, descriptors and the
  `generated_controls.zig` / `generated_viewctx.zig` / `generated_events.zig` MVU
  artifacts, runtime, devtools, CLI. It no longer owns the projection manifests or
  generated bindings.
- **zig-winui-gallery** (this repo) — the gallery app only: all Zig sources under
  `src/` (app modules + `src/Samples/`), `assets/` (all image and data assets),
  gallery docs and gallery-specific agent skills.

During staging all dependencies are **path deps**: `../zig-winui-reactor` → `../zig-winui`
→ `../zig-winrt`. `win32` is a direct dependency because gallery source
imports `@import("win32")` in ~15 places.

## Build

```bash
zig build                    # compile + install exe and all assets into zig-out/bin
zig build run                # ⚠ launches the GUI (long-running; do not foreground)
zig build test --summary all # 2 gallery unit tests
```

- WinAppSDK is pinned at **2.6.5.0** across zig-winrt, zig-winui and zig-winui-reactor
  (must match the WinMD used for the generated bindings in zig-winui).
- Windows GUI subsystem by default; `-Dconsole-subsystem=true` shows a terminal.
- `-Ddevtools=true` / `-Dself-contained=true` are forwarded into the reactor
  dependency; devtools code is never embedded in the gallery module itself.
- Sources live under `assets/` (e.g. `assets/ControlImages/<Name>.png`,
  `assets/HomeHeaderTiles/...`, `assets/DesignAssets/...`, `assets/SampleMedia/...`,
  `assets/data/ControlInfoData.json`), but staging keeps the original exe-side
  layout so runtime `ms-appx:///` URIs keep resolving: `ControlImages/<Name>.png`,
  `HomeHeaderTiles/...`, `DesignAssets/...`, `SampleMedia/...` beside the exe,
  plus `gallery-sample.png`, `GalleryIcon.ico`, `titlebar-icon.png`,
  `GalleryHeaderImage.png`.

## Layout

| Path                                                                                                            | Contents                                                                             |
| --------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------ |
| `src/main.zig`, `src/model.zig`, `src/catalog.zig`, `src/shell.zig`, `src/pages.zig`, `src/control_example.zig` | App entry + state/navigation/shell                                                   |
| `src/*.zig` (support)                                                                                           | dialog/platform/rich-text/theme/theme-shadow/windowing/copy/source-highlight bridges |
| `src/Samples/`                                                                                                  | One Zig module per control page                                                      |
| `assets/` (incl. `ControlImages/`, `data/`, `DesignAssets/`, `HomeHeaderTiles/`, `SampleMedia/`)                | Data + image assets                                                                  |
| `docs/gallery/`                                                                                                 | 1:1 review protocol and per-page gap/review docs                                     |
| `.agents/skills/`                                                                                               | Gallery-specific skills (1:1, missing-control, distill, gallery-page)                |

## Verification protocol

See `docs/gallery/README.md` and `docs/overview/03-plan.md` §11 in zig-winui-reactor
for the 1:1 alignment and acceptance protocol. Never kill gallery processes by name;
distinguish instances by PID (multi-agent rule).
