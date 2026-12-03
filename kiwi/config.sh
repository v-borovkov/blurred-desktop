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

if [ -d /home/live ]; then
    cp -a /etc/skel/. /home/live/
    sed -i "s|\$HOME|/home/live|g" /home/live/.config/wayfire.ini /home/live/.config/blurred_files/settings.ini 2>/dev/null || true
    chown -R live:users /home/live
fi

# Ensure Wayfire & cage boot cleanly on GPUs without 3D firmware or VMs
echo "WLR_RENDERER_ALLOW_SOFTWARE=1" >> /etc/environment
