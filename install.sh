#!/usr/bin/env bash
set -euo pipefail

ORG_URL="https://github.com"
BUILD_ROOT="${BLURRED_BUILD_DIR:-$HOME/.cache/blurred-desktop-build}"
WITH_GREETER=0

for arg in "$@"; do
    case "$arg" in
        --with-greeter) WITH_GREETER=1 ;;
        -h|--help)
            echo "Usage: ./install.sh [--with-greeter]"
            exit 0
            ;;
    esac
done

REPOS=(
    blurred-decor
    blurred-panel
    blurred-dock
    blurred-files
    blurred-settings
    blurred-viewer
    blurred-welcome
)

if [ "$WITH_GREETER" -eq 1 ]; then
    REPOS+=(blurred-greeter)
fi

echo "==> Building Blurred Desktop Suite in $BUILD_ROOT"
mkdir -p "$BUILD_ROOT"

for repo in "${REPOS[@]}"; do
    echo ""
    echo "==> [$repo]"
    if [ -d "$BUILD_ROOT/$repo/.git" ]; then
        git -C "$BUILD_ROOT/$repo" pull --ff-only
    else
        git clone "$ORG_URL/$repo.git" "$BUILD_ROOT/$repo"
    fi
    make -C "$BUILD_ROOT/$repo" -j"$(nproc)"
    sudo make -C "$BUILD_ROOT/$repo" install
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

mkdir -p "$HOME/.config/blurred"
if [ ! -f "$HOME/.config/blurred/theme.ini" ]; then
    cp "$SCRIPT_DIR/configs/theme.ini" "$HOME/.config/blurred/theme.ini"
    echo "==> Installed default ~/.config/blurred/theme.ini"
fi

if [ ! -f "$HOME/.config/wayfire.ini" ]; then
    cp "$SCRIPT_DIR/configs/wayfire.ini" "$HOME/.config/wayfire.ini"
    echo "==> Installed default ~/.config/wayfire.ini"
else
    echo "==> Existing ~/.config/wayfire.ini preserved (reference template in $SCRIPT_DIR/configs/wayfire.ini)"
fi

if [ "$WITH_GREETER" -eq 1 ]; then
    sudo mkdir -p /etc/blurred /var/cache/blurred-greeter /usr/local/share/blurred_greeter
    sudo cp -f "$HOME/.config/blurred/theme.ini" /etc/blurred/theme.ini
    sudo chmod 644 /etc/blurred/theme.ini
    if id greeter >/dev/null 2>&1; then
        sudo chown -R greeter:greeter /var/cache/blurred-greeter
        if [ -f /etc/greetd/config.toml ]; then
            sudo cp -n /etc/greetd/config.toml /etc/greetd/config.toml.bak
        fi
        sudo tee /etc/greetd/config.toml >/dev/null << 'GTEOF'
[terminal]
vt = 1

[default_session]
command = "cage -s -- blurred_greeter"
user = "greeter"
GTEOF
        sudo chown greeter:greeter /etc/greetd/config.toml
        echo "==> Configured /etc/greetd/config.toml for blurred_greeter"
    fi
fi

echo ""
echo "==> Blurred Desktop Suite installation complete! Select 'Wayfire' at login."
