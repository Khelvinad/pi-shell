#!/bin/bash
# Makes the shell's file explorer the portal file chooser and file manager. --links only refreshes the portal dir
set -e
HERE="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
CONF="${XDG_CONFIG_HOME:-$HOME/.config}"

# xdg-desktop-portal reads one portals dir (XDG_DESKTOP_PORTAL_DIR): mirror system backends and add ours
PD="$DATA/xdg-desktop-portal/portals"
mkdir -p "$PD"
find "$PD" -maxdepth 1 -type l ! -exec test -e {} \; -delete
for f in /usr/share/xdg-desktop-portal/portals/*.portal; do ln -sfn "$f" "$PD/$(basename "$f")"; done
ln -sfn "$HERE/quickshell.portal" "$PD/quickshell.portal"
[ "$1" = "--links" ] && exit 0

# D-Bus activation (both names live in qs-portal.service)
mkdir -p "$DATA/dbus-1/services" "$CONF/systemd/user"
ln -sfn "$HERE/qs-portal.service" "$CONF/systemd/user/qs-portal.service"
for n in org.freedesktop.impl.portal.desktop.quickshell org.freedesktop.FileManager1; do
    printf '[D-BUS Service]\nName=%s\nExec=/usr/bin/python3 %s/qs_portal.py\nSystemdService=qs-portal.service\n' \
        "$n" "$HERE" > "$DATA/dbus-1/services/$n.service"
done
systemctl --user daemon-reload

# portals.conf: FileChooser → quickshell (GTK as fallback)
PC="$CONF/xdg-desktop-portal/portals.conf"
mkdir -p "$(dirname "$PC")"
[ -f "$PC" ] || printf '[preferred]\ndefault=hyprland;gtk\n' > "$PC"
if grep -q '^org.freedesktop.impl.portal.FileChooser=' "$PC"; then
    sed -i 's/^org.freedesktop.impl.portal.FileChooser=.*/org.freedesktop.impl.portal.FileChooser=quickshell;gtk/' "$PC"
else
    sed -i '/^\[preferred\]/a org.freedesktop.impl.portal.FileChooser=quickshell;gtk' "$PC"
fi

# folders open in the shell explorer
mkdir -p "$DATA/applications"
cat > "$DATA/applications/quickshell-files.desktop" <<DESK
[Desktop Entry]
Type=Application
Name=Archivos (Quickshell)
Name[en]=Files (Quickshell)
Comment=Quickshell file explorer
Icon=system-file-manager
Exec=$HERE/qs-open.sh %U
MimeType=inode/directory;
NoDisplay=true
Terminal=false
DESK
xdg-mime default quickshell-files.desktop inode/directory
update-desktop-database "$DATA/applications" 2>/dev/null || true

# Firefox only uses the portal picker when asked to
for ini in "$CONF/mozilla/firefox/profiles.ini" "$HOME/.mozilla/firefox/profiles.ini"; do
    [ -f "$ini" ] || continue
    base="$(dirname "$ini")"
    grep '^Path=' "$ini" | cut -d= -f2- | while read -r prof; do
        [[ "$prof" = /* ]] || prof="$base/$prof"
        [ -d "$prof" ] || continue
        uj="$prof/user.js"
        grep -q 'widget.use-xdg-desktop-portal.file-picker' "$uj" 2>/dev/null ||
            echo 'user_pref("widget.use-xdg-desktop-portal.file-picker", 1);' >> "$uj"
    done
done
echo "quickshell file dialogs installed"
