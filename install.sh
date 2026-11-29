#!/usr/bin/env bash
set -euo pipefail

ORG_URL="${BLURRED_ORG_URL:-https://github.com}"
BUILD_ROOT="${BLURRED_BUILD_ROOT:-$HOME/.cache/blurred-desktop-src}"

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
)

echo "==> Installing system dependencies..."
if command -v zypper >/dev/null 2>&1; then
    sudo zypper install -y gcc gcc-c++ make meson ninja pkg-config git \
        'pkgconfig(gtk4)' 'pkgconfig(gtk4-layer-shell-0)' 'pkgconfig(wayfire)' \
        'pkgconfig(wf-config)' 'pkgconfig(poppler-glib)' 'pkgconfig(libwebp)'
elif command -v dnf >/dev/null 2>&1; then
    sudo dnf install -y gcc gcc-c++ make meson ninja-build pkgconf-pkg-config git \
        'pkgconfig(gtk4)' 'pkgconfig(gtk4-layer-shell-0)' 'pkgconfig(wayfire)' \
        'pkgconfig(wf-config)' 'pkgconfig(poppler-glib)' 'pkgconfig(libwebp)'
elif command -v apt-get >/dev/null 2>&1; then
    sudo apt-get update
    sudo apt-get install -y build-essential meson ninja-build pkg-config git \
        libgtk-4-dev libgtk4-layer-shell-dev wayfire libwf-config-dev \
        libpoppler-glib-dev libwebp-dev
fi

mkdir -p "$BUILD_ROOT"
for repo in "${REPOS[@]}"; do
    echo "==> Building & installing $repo..."
    if [ -d "$BUILD_ROOT/$repo/.git" ]; then
        git -C "$BUILD_ROOT/$repo" pull --ff-only
    else
        git clone "$ORG_URL/$repo.git" "$BUILD_ROOT/$repo"
    fi

    cd "$BUILD_ROOT/$repo"
    if [ -f "meson.build" ]; then
        meson setup build --wipe || meson setup build
        ninja -C build
        sudo ninja -C build install
    elif [ -f "Makefile" ]; then
        make -j"$(nproc)"
        sudo make install
    fi
done

echo "==> Blurred Desktop Suite installation complete!"
