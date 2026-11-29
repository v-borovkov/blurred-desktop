# Blurred Desktop Suite

> **Note:** Blurred Desktop Suite is currently in **alpha**. While core features and automated tests are in place, please report any compositor-specific quirks or edge cases via GitHub Issues.

A hardware-accelerated, frosted-glass superellipse desktop environment for **Wayfire / Wayland**, built in C17 / C++20 and GTK4 + Cairo with live theme synchronization (`~/.config/blurred/theme.ini`).

## Included Components (12 Repositories)

### Core Shell & Compositor (Beta)
- **`blurred-decor`** — Wayfire C++ decoration plugin rendering unclamped superellipse window frames, inner bevels, and dynamic outer shadows.
- **`blurred-panel`** — Wayland top bar with live clock, system tray, audio/network/battery controls, and workspace switcher.
- **`blurred-dock`** — Floating frosted superellipse application dock with running indicators and full-screen app launcher grid.
- **`blurred-files`** — Dual-surface file manager with sculpted 3D concave header, live thumbnails, breadcrumbs, and marquee selection.
- **`blurred-settings`** — Live theme & compositor customizer (accent gradients, glass opacity, blur strength, superellipse curvature, Light/Dark mode).
- **`blurred-greeter`** — Frosted superellipse Wayland session greeter (`greetd`).

### Desktop Applications & Utilities (Alpha)
- **`blurred-viewer`** — Hardware-accelerated image viewer with zoom, rotation, and folder filmstrip navigation.
- **`blurred-welcome`** — Interactive onboarding tour, quick theme presets, and desktop shortcuts hub.
- **`blurred-monitor`** — Live 60-second Cairo sparkline system monitor (CPU, Memory & Swap, Network I/O) and process manager.
- **`blurred-calculator`** — Standard & scientific calculator with in-display scrollable calculation tape.
- **`blurred-pdf`** — Continuous fit-to-width PDF viewer with interactive Cairo signature pad and signed PDF export.
- **`blurred-editor`** — Multi-tab text and code editor with synced line-number gutter, syntax highlighting, and Find & Replace.

## Quick Install
```bash
./install.sh
```
