# Blurred Desktop Suite

**Note:** Blurred Desktop Suite is currently in **alpha**. Please report any compositor-specific quirks or edge cases via GitHub Issues.

![Blurred Desktop Preview](screenshots/screen1.png)

A hardware-accelerated, frosted-glass superellipse desktop environment for **Wayfire / Wayland**, built in C17 / C++20 and GTK4 + Cairo with live theme synchronization (`~/.config/blurred/theme.ini`).

## Included Components (13 Repositories)
- **Core Shell & Compositor:** `blurred-decor`, `blurred-panel`, `blurred-dock`, `blurred-files`, `blurred-settings`, `blurred-greeter`
- **Desktop Applications & Utilities:** `blurred-viewer`, `blurred-player`, `blurred-welcome`, `blurred-monitor`, `blurred-calculator`, `blurred-pdf`, `blurred-editor`

## Installation
- **Online Install:** `git clone https://github.com && cd blurred-desktop && ./install.sh`
- **Offline Portable USB Bundle:** Run `./install.sh --bundle` on your main machine, then extract `blurred-desktop-portable.tar.gz` on the target PC and run `./install.sh --offline`.
- **Configs & Portals Only:** `./install.sh --configs-only`
