#!/bin/bash
set -euxo pipefail

test -f /.kconfig && . /.kconfig
test -f /.profile && . /.profile

echo "Blurred-OS" > /etc/hostname

systemctl set-default graphical.target
systemctl enable NetworkManager.service
systemctl enable bluetooth.service
systemctl enable greetd.service

id -u greeter >/dev/null 2>&1 || useradd -r -M -G video,input,render -s /sbin/nologin greeter
mkdir -p /etc/greetd
chown -R greeter:greeter /etc/greetd

echo "%wheel ALL=(ALL:ALL) NOPASSWD: ALL" > /etc/sudoers.d/10-blurred-wheel
chmod 440 /etc/sudoers.d/10-blurred-wheel

echo "/usr/local/lib64" > /etc/ld.so.conf.d/blurred-local.conf
echo "/usr/local/lib" >> /etc/ld.so.conf.d/blurred-local.conf
ldconfig
update-desktop-database /usr/local/share/applications /usr/share/applications || true
gtk4-update-icon-cache -f -t /usr/local/share/icons/hicolor || true


# Passwordless polkit authentication for wheel group (no password prompts on LiveCD)
mkdir -p /etc/polkit-1/rules.d
cat << 'PK_EOF' > /etc/polkit-1/rules.d/49-blurred-wheel.rules
polkit.addRule(function(action, subject) {
    if (subject.isInGroup("wheel")) {
        return polkit.Result.YES;
    }
});
PK_EOF

# Mirror all /usr/local/share icons & desktop entries into /usr/share after RPMs install, then rebuild caches
mkdir -p /usr/share/icons/hicolor/scalable/apps /usr/share/applications
cp -af /usr/local/share/icons/hicolor/scalable/apps/* /usr/share/icons/hicolor/scalable/apps/ 2>/dev/null || true
cp -af /usr/local/share/applications/* /usr/share/applications/ 2>/dev/null || true
for d in /usr/share/icons/* /usr/local/share/icons/*; do
    [ -d "$d" ] && gtk-update-icon-cache -f -t "$d" 2>/dev/null || true
    [ -d "$d" ] && gtk4-update-icon-cache -f -t "$d" 2>/dev/null || true
done
update-desktop-database /usr/share/applications /usr/local/share/applications 2>/dev/null || true

for d in /usr/share/icons/* /usr/local/share/icons/*; do
    [ -d "$d" ] && gtk-update-icon-cache -f -t "$d" 2>/dev/null || true
done

# Override RPM calamares.desktop so it launches passwordless via sudo -E and matches dock StartupWMClass
cp -f /etc/skel/Desktop/Install-Blurred-OS.desktop /usr/share/applications/calamares.desktop
rm -f /usr/share/applications/install-blurred-os.desktop

# Ensure Live user Desktop & Calamares launcher exist
mkdir -p /home/live/Desktop
cp -a /etc/skel/Desktop/. /home/live/Desktop/ 2>/dev/null || true
chown -R live:users /home/live

if [ -d /home/live ]; then
    cp -a /etc/skel/. /home/live/
    sed -i "s|\$HOME|/home/live|g" /home/live/.config/wayfire.ini /home/live/.config/blurred_files/settings.ini 2>/dev/null || true
    chown -R live:users /home/live
fi

# Ensure Wayfire & cage boot cleanly on GPUs without 3D firmware or VMs
echo "WLR_RENDERER_ALLOW_SOFTWARE=1" >> /etc/environment

# Allow empty-password PAM login for LiveCD 'live' user
pam-config -a --nullok 2>/dev/null || true
if [ -f /etc/pam.d/greetd ]; then
    sed -i 's/pam_unix.so/pam_unix.so nullok/g' /etc/pam.d/greetd
fi

# Auto-login 'live' user directly into Wayfire on LiveCD boot
cat << 'GREETD_LIVE_EOF' > /etc/greetd/config.toml
[terminal]
vt = 1

[initial_session]
command = "/usr/local/bin/blurred-wayland-exec wayfire"
user = "live"

[default_session]
command = "/usr/local/bin/blurred-wayland-exec wayfire"
user = "live"
GREETD_LIVE_EOF
chown -R greeter:greeter /etc/greetd

# Override RPM calamares.desktop so it launches passwordless via sudo -E and matches Dock StartupWMClass
cat << 'CAL_SYS_EOF' > /usr/share/applications/calamares.desktop
[Desktop Entry]
Name=Install Blurred OS
Comment=Install Blurred OS to your hard drive
Exec=sudo -E calamares
Icon=calamares
StartupWMClass=calamares
Terminal=false
Type=Application
Categories=System;
CAL_SYS_EOF
mkdir -p /etc/skel/Desktop /home/live/Desktop
cp -f /usr/share/applications/calamares.desktop /etc/skel/Desktop/Install-Blurred-OS.desktop
cp -f /usr/share/applications/calamares.desktop /home/live/Desktop/Install-Blurred-OS.desktop
chmod +x /etc/skel/Desktop/Install-Blurred-OS.desktop /home/live/Desktop/Install-Blurred-OS.desktop
chown -R live:users /home/live

# Restore blurred_greeter login screen and remove 'live' user when Calamares installs to disk
mkdir -p /etc/calamares/modules
cat << 'CAL_SHELL_EOF' > /etc/calamares/modules/shellprocess-blurred.conf
---
dontChroot: false
timeout: 30
script:
  - |
    cat << 'G_INST' > /etc/greetd/config.toml
    [terminal]
    vt = 1

    [default_session]
    command = "/usr/local/bin/blurred-wayland-exec env XCURSOR_THEME=volantes-light-cursors XCURSOR_SIZE=32 cage -s -- blurred_greeter"
    user = "greeter"
    G_INST
  - "chown -R greeter:greeter /etc/greetd"
  - "userdel -r live || true"
CAL_SHELL_EOF

# Verify every binary referenced by greetd, Wayfire, and desktop entries actually exists in the image
for bin in /usr/local/bin/blurred-wayland-exec /usr/bin/wayfire /usr/bin/blurred_panel /usr/local/bin/blurred_dock /usr/local/bin/blurred_files /usr/bin/calamares /usr/bin/foot; do
    if [ ! -x "$bin" ]; then
        echo "FATAL: Missing required executable $bin in ISO image!" >&2
        exit 1
    fi
done
