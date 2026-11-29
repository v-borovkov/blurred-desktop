# Blurred Desktop Suite

> **Note:** Blurred Desktop Suite is currently in **alpha**. While core features and automated tests are in place, please report any compositor-specific quirks or edge cases via GitHub Issues.

A cohesive Wayland desktop environment built around **Wayfire**, **pure C**, **GTK4 (`gtk4-layer-shell`)**, and **Cairo superellipse glass geometry** with live-synchronized accent gradients and Kawase blur.

## Suite Components

| Repository | Role | Standalone Compatible? |
| :--- | :--- | :--- |
| **[blurred-decor](https://github.com/blurred-decor)** | Wayfire server-side decoration plugin wrapping third-party windows in superellipse glass & glowing window controls | Wayfire only |
| **[blurred-panel](https://github.com/blurred-panel)** | Translucent superellipse Wayland top bar | Wayland (`wlr-layer-shell`) |
| **[blurred-dock](https://github.com/blurred-dock)** | Translucent Wayland dock with live drag-and-drop pinning & 2-in-1 app grid launcher | Wayland (`wlr-layer-shell`) |
| **[blurred-files](https://github.com/blurred-files)** | Superellipse glass file manager & `--desktop` icon/wallpaper layer | Yes (`--desktop` requires `wlr-layer-shell`) |
| **[blurred-settings](https://github.com/blurred-settings)** | Unified Control Center for live theme colors, superellipse curves, blur physics, displays, wallpapers, and cursors/icons | Blurred Suite / Wayfire only |
| **[blurred-greeter](https://github.com/blurred-greeter)** | Superellipse glass `greetd` login manager with automatic user preselection & session persistence | `greetd` + Wayland |
| **[blurred-viewer](https://github.com/blurred-viewer)** | Hardware-accelerated superellipse glass image viewer | Yes |

## Prerequisites

Install development headers for:
- `wayfire` (with `blur` and `foreign-toplevel` plugins)
- `gtk4` and `gtk4-layer-shell`
- `gio-unix-2.0`, `cairo`, `pango`
- `swaybg` (wallpaper daemon) and `cage` + `greetd` (optional, for `blurred-greeter`)

## Quick Install

```bash
git clone https://github.com/blurred-desktop.git
cd blurred-desktop
./install.sh                # Installs core desktop suite
./install.sh --with-greeter # Also installs & configures blurred-greeter for greetd
```
