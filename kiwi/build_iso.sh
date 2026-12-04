#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
STAGE_ROOT="$SCRIPT_DIR/root"
OUT_DIR="${1:-$HOME/blurred-os-iso}"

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

if ! command -v kiwi-ng >/dev/null 2>&1; then
    echo "==> Installing python3-kiwi on host..."
    sudo zypper --non-interactive install -y python3-kiwi
fi

echo "==> Staging Blurred Desktop Suite into $STAGE_ROOT..."
rm -rf "$STAGE_ROOT"
mkdir -p "$STAGE_ROOT/etc/skel/.config/blurred" \
         "$STAGE_ROOT/etc/skel/.config/blurred_panel" \
         "$STAGE_ROOT/etc/skel/.config/blurred_dock" \
         "$STAGE_ROOT/etc/skel/.config/blurred_files" \
         "$STAGE_ROOT/etc/skel/.config/xdg-desktop-portal" \
         "$STAGE_ROOT/etc/skel/.config/systemd/user/default.target.wants" "$STAGE_ROOT/etc/skel/.config/environment.d" \
         "$STAGE_ROOT/etc/skel/.local/share/dbus-1/services" \
         "$STAGE_ROOT/etc/skel/.local/share/wallpapers/blurred" \
         "$STAGE_ROOT/etc/skel/Desktop" \
         "$STAGE_ROOT/etc/greetd" \
         "$STAGE_ROOT/usr/share/wayland-sessions"

for repo in "${REPOS[@]}"; do
    SRC_DIR="$HOME/$repo"
    [ -d "$SRC_DIR" ] || SRC_DIR="$HOME/.cache/blurred-desktop-src/$repo"
    if [ ! -d "$SRC_DIR" ]; then
        echo "ERROR: Missing source directory for $repo"
        exit 1
    fi
    echo "  -> Building & staging $repo..."
    cd "$SRC_DIR"
    make clean || true
    make -j"$(nproc)"
    make install DESTDIR="$STAGE_ROOT"
done

cp -a "$REPO_ROOT/configs/wayfire.ini" "$STAGE_ROOT/etc/skel/.config/wayfire.ini"
cp -a "$REPO_ROOT/configs/blurred/theme.ini" "$STAGE_ROOT/etc/skel/.config/blurred/theme.ini"
cp -a "$REPO_ROOT/configs/blurred_panel/panel.ini" "$STAGE_ROOT/etc/skel/.config/blurred_panel/panel.ini"
cp -a "$REPO_ROOT/configs/blurred_dock/dock.ini" "$STAGE_ROOT/etc/skel/.config/blurred_dock/dock.ini"
cp -a "$REPO_ROOT/configs/blurred_files/settings.ini" "$STAGE_ROOT/etc/skel/.config/blurred_files/settings.ini"
cp -a "$REPO_ROOT/configs/xdg-desktop-portal/portals.conf" "$STAGE_ROOT/etc/skel/.config/xdg-desktop-portal/portals.conf"
cp -a "$REPO_ROOT/configs/xdg-desktop-portal/portals.conf" "$STAGE_ROOT/etc/skel/.config/xdg-desktop-portal/wayfire-portals.conf"
cp -a "$REPO_ROOT/configs/xdg-desktop-portal/portals.conf" "$STAGE_ROOT/etc/skel/.config/xdg-desktop-portal/Wayfire-portals.conf"
cp -a "$REPO_ROOT/configs/systemd/user/blurred-files-portal.service" "$STAGE_ROOT/etc/skel/.config/systemd/user/blurred-files-portal.service"
cp -a "$REPO_ROOT/configs/environment.d/blurred.conf" "$STAGE_ROOT/etc/skel/.config/environment.d/blurred.conf"
cp -a "$REPO_ROOT/wallpapers/"* "$STAGE_ROOT/etc/skel/.local/share/wallpapers/blurred/" 2>/dev/null || true

cat << 'DBUS_EOF' > "$STAGE_ROOT/etc/skel/.local/share/dbus-1/services/org.freedesktop.impl.portal.desktop.blurred.service"
[D-Bus Service]
Name=org.freedesktop.impl.portal.desktop.blurred
Exec=/usr/local/bin/blurred_files --portal
SystemdService=blurred-files-portal.service
DBUS_EOF

ln -sf ../blurred-files-portal.service "$STAGE_ROOT/etc/skel/.config/systemd/user/default.target.wants/blurred-files-portal.service"

install -Dm755 "$REPO_ROOT/scripts/blurred-update" "$STAGE_ROOT/usr/local/bin/blurred-update"
install -Dm755 "$REPO_ROOT/scripts/blurred-wayland-exec" "$STAGE_ROOT/usr/local/bin/blurred-wayland-exec"
cp -a "$REPO_ROOT/configs/greetd/config.toml" "$STAGE_ROOT/etc/greetd/config.toml"
cp -a "$REPO_ROOT/configs/greetd/environments" "$STAGE_ROOT/etc/greetd/environments"
cp -a "$REPO_ROOT/configs/wayland-sessions/blurred-wayfire.desktop" "$STAGE_ROOT/usr/share/wayland-sessions/blurred-wayfire.desktop"

cat << 'CAL_EOF' > "$STAGE_ROOT/etc/skel/Desktop/install-blurred-os.desktop"
[Desktop Entry]
Name=Install Blurred OS
Comment=Install Blurred OS to your hard drive
Exec=sudo calamares
Icon=system-software-install
Terminal=false
Type=Application
Categories=System;
CAL_EOF
chmod +x "$STAGE_ROOT/etc/skel/Desktop/install-blurred-os.desktop"

echo "==> Building bootable hybrid Live/Install ISO via kiwi-ng..."
sudo rm -rf "$OUT_DIR"
sudo kiwi-ng --type iso system build --description "$SCRIPT_DIR" --target-dir "$OUT_DIR"
sudo chown -R "${USER:-$(id -un)}":users "$OUT_DIR"
ls -lh "$OUT_DIR"/*.iso
