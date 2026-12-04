#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ORG_URL="${BLURRED_ORG_URL:-https://github.com/v-borovkov}"
BUILD_ROOT="${BLURRED_BUILD_ROOT:-$HOME/.cache/blurred-desktop-src}"
MODE="${1:-online}"

REPOS=(
    "blurred-decor"
    "blurred-panel"
    "blurred-dock"
    "blurred-files"
    "blurred-settings"
    "blurred-greeter"
    "blurred-viewer"
    "blurred-welcome"
    "blurred-monitor"
    "blurred-calculator"
    "blurred-pdf"
    "blurred-editor"
    "blurred-player"
)

if [ "$MODE" = "--bundle" ]; then
    OUT_TAR="${2:-$HOME/blurred-desktop-portable.tar.gz}"
    TMP_STAGE="$(mktemp -d)"
    trap 'rm -rf "$TMP_STAGE"' EXIT
    mkdir -p "$TMP_STAGE/blurred-desktop/sources"
    cp -a "$SCRIPT_DIR/install.sh" "$SCRIPT_DIR/README.md" "$SCRIPT_DIR/LICENSE" "$SCRIPT_DIR/configs" "$SCRIPT_DIR/wallpapers" "$TMP_STAGE/blurred-desktop/"
    for repo in "${REPOS[@]}"; do
        if [ -d "$HOME/$repo/.git" ]; then
            git clone --depth=1 "file://$HOME/$repo" "$TMP_STAGE/blurred-desktop/sources/$repo"
        elif [ -d "$BUILD_ROOT/$repo/.git" ]; then
            git clone --depth=1 "file://$BUILD_ROOT/$repo" "$TMP_STAGE/blurred-desktop/sources/$repo"
        else
            git clone --depth=1 "$ORG_URL/$repo.git" "$TMP_STAGE/blurred-desktop/sources/$repo"
        fi
        rm -rf "$TMP_STAGE/blurred-desktop/sources/$repo/.git"
    done
    tar -czf "$OUT_TAR" -C "$TMP_STAGE" blurred-desktop
    echo "==> Created offline USB bundle: $OUT_TAR"
    echo "    Copy it to any PC, extract, and run: ./install.sh --offline"
    exit 0
fi

install_system_deps() {
    echo "==> Installing system dependencies..."
    if command -v zypper >/dev/null 2>&1; then
        sudo zypper --non-interactive install -y \
            gcc gcc-c++ make meson ninja pkgconf-pkg-config git wayfire mako swaybg \
            xdg-desktop-portal xdg-desktop-portal-wlr foot wlsunset swayidle swaylock xsettingsd polkit-gnome hyprpicker wlr-randr grim slurp wl-clipboard brightnessctl playerctl pavucontrol NetworkManager bluez greetd cage \
            'pkgconfig(gtk4)' 'pkgconfig(gtk4-layer-shell-0)' 'pkgconfig(wayfire)' \
            'pkgconfig(wf-config)' 'pkgconfig(poppler-glib)' 'pkgconfig(libwebp)'
    elif command -v dnf >/dev/null 2>&1; then
        sudo dnf install -y \
            gcc gcc-c++ make meson ninja-build pkgconf-pkg-config git wayfire mako swaybg \
            xdg-desktop-portal xdg-desktop-portal-wlr foot wlsunset swayidle swaylock xsettingsd polkit-gnome hyprpicker wlr-randr grim slurp wl-clipboard brightnessctl playerctl pavucontrol network-manager-applet bluez greetd cage \
            'pkgconfig(gtk4)' 'pkgconfig(gtk4-layer-shell-0)' 'pkgconfig(wayfire)' \
            'pkgconfig(wf-config)' 'pkgconfig(poppler-glib)' 'pkgconfig(libwebp)'
    elif command -v apt-get >/dev/null 2>&1; then
        if command -v pikman >/dev/null 2>&1; then
            echo "==> PikaOS detected: syncing repositories via pikman..."
            sudo pikman update || true
            sudo pikman upgrade -y || true
        else
            sudo apt-get update
            sudo apt-get --fix-broken install -y || true
            sudo apt-get dist-upgrade -y || true
        fi

        # Core GTK4 build toolchain (required for all suite apps)
        sudo apt-get install -y \
            build-essential pkg-config git libgtk-4-dev libgtk4-layer-shell-dev

        # Per-package install so a rolling repo version skew on one package never aborts the suite
        for pkg in wayfire mako-notifier swaybg xdg-desktop-portal xdg-desktop-portal-wlr \
                   libpoppler-glib-dev libwebp-dev meson ninja-build \
                   foot wlsunset swayidle swaylock xsettingsd grim slurp wl-clipboard \
                   brightnessctl playerctl pavucontrol bluez \
                   wayfire-dev libwf-config-dev hyprpicker wlr-randr \
                   policykit-1-gnome polkit-gnome network-manager-gnome \
                   network-manager-applet greetd cage; do
            sudo apt-get install -y "$pkg" 2>/dev/null || echo "Note: skipping unavailable/conflicting package $pkg"
        done
    elif command -v pacman >/dev/null 2>&1; then
        sudo pacman -S --needed --noconfirm \
            base-devel meson ninja pkgconf git wayfire mako swaybg \
            xdg-desktop-portal xdg-desktop-portal-wlr foot wlsunset swayidle swaylock xsettingsd polkit-gnome hyprpicker wlr-randr grim slurp wl-clipboard brightnessctl playerctl pavucontrol networkmanager bluez greetd cage gtk4 gtk4-layer-shell wf-config poppler-glib libwebp
    fi
}

deploy_configs() {
    echo "==> Deploying Blurred Desktop configs & portals..."
    BACKUP_DIR="$HOME/.config/blurred-backup-$(date +%Y%m%d-%H%M%S)"
    mkdir -p "$HOME/.config/blurred" "$HOME/.config/blurred_panel" "$HOME/.config/blurred_dock" \
             "$HOME/.config/blurred_files" "$HOME/.config/xdg-desktop-portal" \
             "$HOME/.config/systemd/user" "$HOME/.config/environment.d" "$HOME/.local/share/dbus-1/services"

    mkdir -p "$HOME/.local/share/wallpapers/blurred"
    if [ -d "$SCRIPT_DIR/wallpapers" ]; then
        cp -a "$SCRIPT_DIR/wallpapers/"* "$HOME/.local/share/wallpapers/blurred/" 2>/dev/null || true
    fi

    for rel in wayfire.ini blurred/theme.ini blurred_panel/panel.ini blurred_dock/dock.ini \
               blurred_files/settings.ini xdg-desktop-portal/portals.conf \
               systemd/user/blurred-files-portal.service environment.d/blurred.conf; do
        if [ -f "$SCRIPT_DIR/configs/$rel" ]; then
            if [ -f "$HOME/.config/$rel" ]; then
                mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
                cp -a "$HOME/.config/$rel" "$BACKUP_DIR/$rel"
            fi
            sed "s|\$HOME|$HOME|g" "$SCRIPT_DIR/configs/$rel" > "$HOME/.config/$rel"
            if [ "$rel" = "wayfire.ini" ] && ! pkg-config --exists wayfire wf-config 2>/dev/null; then
                sed -i 's/ blurred-decor//g' "$HOME/.config/wayfire.ini"
            fi
        fi
    done

    cp -a "$HOME/.config/xdg-desktop-portal/portals.conf" "$HOME/.config/xdg-desktop-portal/wayfire-portals.conf"
    cp -a "$HOME/.config/xdg-desktop-portal/portals.conf" "$HOME/.config/xdg-desktop-portal/Wayfire-portals.conf"

    cat << 'DBUS_EOF' > "$HOME/.local/share/dbus-1/services/org.freedesktop.impl.portal.desktop.blurred.service"
[D-Bus Service]
Name=org.freedesktop.impl.portal.desktop.blurred
Exec=/usr/local/bin/blurred_files --portal
SystemdService=blurred-files-portal.service
DBUS_EOF

    if [ -f "$SCRIPT_DIR/configs/wayland-sessions/blurred-wayfire.desktop" ]; then
        sudo install -Dm644 "$SCRIPT_DIR/configs/wayland-sessions/blurred-wayfire.desktop" \
            /usr/share/wayland-sessions/blurred-wayfire.desktop
    fi

    if [ "${2:-}" = "--with-greetd" ] && [ -d "$SCRIPT_DIR/configs/greetd" ] && command -v greetd >/dev/null 2>&1 && command -v cage >/dev/null 2>&1 && command -v wayfire >/dev/null 2>&1 && [ -x /usr/local/bin/blurred_greeter ]; then
        echo "==> Configuring greetd + blurred_greeter login manager..."
        GREETER_USER="greeter"
        if id -u _greetd >/dev/null 2>&1; then
            GREETER_USER="_greetd"
        fi
        sudo mkdir -p /etc/greetd
        if [ -f /etc/greetd/config.toml ]; then
            sudo cp -a /etc/greetd/config.toml "/etc/greetd/config.toml.bak.$(date +%Y%m%d-%H%M%S)"
        fi
        sed "s|^user = .*|user = \"$GREETER_USER\"|" "$SCRIPT_DIR/configs/greetd/config.toml" | sudo tee /etc/greetd/config.toml >/dev/null
        sudo install -Dm644 "$SCRIPT_DIR/configs/greetd/environments" /etc/greetd/environments
        if command -v systemctl >/dev/null 2>&1; then
            sudo systemctl disable display-manager.service 2>/dev/null || true
            sudo systemctl enable greetd.service 2>/dev/null || true
        fi
    else
        echo "==> Keeping existing display manager (greetd/cage/wayfire not all present)."
    fi

    if command -v systemctl >/dev/null 2>&1 && systemctl --user status >/dev/null 2>&1; then
        systemctl --user daemon-reload || true
        systemctl --user enable --now blurred-files-portal.service || true
        systemctl --user restart xdg-desktop-portal || true
    fi
}

if [ "$MODE" != "--configs-only" ] && [ "$MODE" != "--offline" ]; then
    install_system_deps
fi

if [ "$MODE" != "--configs-only" ]; then
    mkdir -p "$BUILD_ROOT"
    for repo in "${REPOS[@]}"; do
        if [ "$repo" = "blurred-decor" ] && ! pkg-config --exists wayfire wf-config 2>/dev/null; then
            echo "==> Skipping blurred-decor (wayfire/wf-config dev headers not installed on this system)."
            continue
        fi
        if [ "$repo" = "blurred-pdf" ] && ! pkg-config --exists poppler-glib 2>/dev/null; then
            echo "==> Skipping blurred-pdf (poppler-glib dev headers not installed on this system)."
            continue
        fi
        echo "==> Building & installing $repo..."
        if [ "$MODE" = "--offline" ] && [ -d "$SCRIPT_DIR/sources/$repo" ]; then
            SRC_DIR="$SCRIPT_DIR/sources/$repo"
        else
            if [ -d "$BUILD_ROOT/$repo/.git" ]; then
                git -C "$BUILD_ROOT/$repo" pull --ff-only
            else
                git clone "$ORG_URL/$repo.git" "$BUILD_ROOT/$repo"
            fi
            SRC_DIR="$BUILD_ROOT/$repo"
        fi

        cd "$SRC_DIR"
        if [ -f "meson.build" ]; then
            meson setup build --wipe || meson setup build
            ninja -C build
            sudo ninja -C build install
        elif [ -f "Makefile" ]; then
            make clean || true
            make -j"$(nproc)"
            sudo make install
        fi
    done
fi

sudo install -Dm755 "$SCRIPT_DIR/scripts/blurred-update" /usr/local/bin/blurred-update
sudo install -Dm755 "$SCRIPT_DIR/scripts/blurred-wayland-exec" /usr/local/bin/blurred-wayland-exec
printf 'export XDG_CURRENT_DESKTOP=Wayfire\nexport GTK_USE_PORTAL=1\n' | sudo tee /etc/profile.d/blurred-portal.sh >/dev/null
deploy_configs
echo "==> Blurred Desktop Suite installation complete! Select 'Blurred Desktop (Wayfire)' at login."
