#!/usr/bin/env python3
from pathlib import Path
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]

def test_kiwi_xml_valid_and_required_packages():
    assert "https://ftp.gwdg.de/pub/opensuse/tumbleweed/repo/oss/" in (ROOT / "kiwi/appliance.kiwi").read_text(), "Invalid GWDG oss mirror URL"
    tree = ET.parse(ROOT / "kiwi/appliance.kiwi")
    xml_root = tree.getroot()
    pkgs = {el.attrib["name"] for el in xml_root.findall(".//packages[@type='image']/package")}
    for required in [
        "wayfire", "greetd", "dbus-1-daemon", "cage", "calamares", "foot", "swaybg", "mako",
        "Mesa-dri", "Mesa-demo-egl", "kernel-firmware-nvidia",
        "papirus-icon-theme", "hicolor-icon-theme", "adwaita-icon-theme",
        "libpulse0", "pulseaudio-utils", "NetworkManager", "upower",
    ]:
        assert required in pkgs, f"Missing required LiveCD package: {required}"
    assert "Mesa-gallium" not in pkgs, "Mesa-gallium does not exist in Tumbleweed"
    assert "libdrm_intel" not in pkgs, "Use libdrm_intel1 instead of libdrm_intel"

def test_livecd_autologin_and_no_password_prompts():
    cfg = (ROOT / "kiwi/config.sh").read_text(encoding="utf-8")
    assert "command = \"dbus-run-session" not in cfg, "Never invoke bare dbus-run-session in greetd; blurred-wayland-exec handles D-Bus safely"
    assert "FATAL: Missing required executable" in cfg, "config.sh must verify all required binaries exist inside chroot before ISO creation"
    assert "nullok" in cfg, "PAM nullok must be enabled so live user auto-login succeeds"
    assert "[initial_session]" in cfg and 'user = "live"' in cfg, "LiveCD must auto-login user live"
    assert "NOPASSWD: ALL" in cfg, "wheel group must have passwordless sudo on LiveCD"
    assert "49-blurred-wheel.rules" in cfg, "polkit wheel rule must be present to prevent password prompts"
    assert "Exec=sudo -E calamares" in cfg, "Calamares desktop entry must run passwordless via sudo -E"
    assert "StartupWMClass=calamares" in cfg, "Calamares desktop entry must match Dock WMClass"
    assert "shellprocess-blurred.conf" in cfg, "Calamares must restore blurred_greeter on disk install"

def test_wayfire_autostart_components():
    wf = (ROOT / "configs/wayfire.ini").read_text(encoding="utf-8")
    assert "blurred_panel" in wf, "wayfire.ini must start blurred_panel"
    assert "blurred_dock" in wf, "wayfire.ini must start blurred_dock"
    assert "blurred_files --desktop" in wf, "wayfire.ini must start desktop icons"
    assert "/etc/skel/Desktop" in wf, "wayfire.ini must sync /etc/skel/Desktop on LiveCD boot"

def test_dock_pinned_apps_and_software_fallback():
    dock = (ROOT / "configs/blurred_dock/dock.ini").read_text(encoding="utf-8")
    assert "pinned_apps=" in dock
    biso = (ROOT / "kiwi/build_iso.sh").read_text(encoding="utf-8")
    assert "pinned_apps=calamares.desktop;" in biso, "Calamares must be pinned in LiveCD dock.ini"
    assert "/usr/share/icons/hicolor/scalable/apps/" in biso, "App icons must be mirrored to /usr/share/icons"

    exec_sh = (ROOT / "scripts/blurred-wayland-exec").read_text(encoding="utf-8")
    assert "llvmpipe" in exec_sh, "blurred-wayland-exec must detect llvmpipe CPU rendering"
    assert "GSK_RENDERER=cairo" in exec_sh, "Software mode must switch GTK4 to cairo so panel/apps render fast"
    assert "blur_by_default = none" in exec_sh
    assert "0.96" in exec_sh, "Software mode must raise window/panel opacity so windows are not 100% transparent"
    assert "gtk-enable-animations=false" in exec_sh, "Software mode must disable GTK CSS transition storms"

if __name__ == "__main__":
    test_kiwi_xml_valid_and_required_packages()
    test_livecd_autologin_and_no_password_prompts()
    test_wayfire_autostart_components()
    test_dock_pinned_apps_and_software_fallback()
    print("All LiveCD & Desktop invariant tests PASSED!")
