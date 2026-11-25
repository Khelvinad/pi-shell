#!/usr/bin/env bash
# Installs the greetd + quickshell greeter (root, idempotent); --enable switches to greetd
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "run with sudo" >&2; exit 1; }
ENABLE=0; [ "${1:-}" = "--enable" ] && ENABLE=1
here="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
APP=/usr/share/iridium-greeter
DATA=/var/lib/iridium-greeter

pacman -Q greetd >/dev/null 2>&1 || pacman -S --needed --noconfirm greetd
getent passwd greeter >/dev/null || systemd-sysusers

# 1. the greeter itself (root-owned, readable by "greeter")
rm -rf "$APP.new"; bash "$here/build.sh" "$APP.new"
rm -rf "$APP"; mv "$APP.new" "$APP"; chmod -R a+rX "$APP"

# 2. data: the greeter owns DATA (writes last-user) + its HOME; each user owns users/<name>
install -d -o greeter -g greeter -m 755 "$DATA" "$DATA/home"
install -d -o root -g root -m 755 "$DATA/users"
getent passwd | awk -F: '$3 >= 1000 && $3 < 60000 && $7 !~ /(nologin|false)$/ {print $1}' | while read -r u; do
    install -d -o "$u" -g "$(id -gn "$u")" -m 755 "$DATA/users/$u"
done
if [ -n "${SUDO_USER:-}" ] && [ ! -s "$DATA/last-user" ]; then
    printf '%s\n' "$SUDO_USER" > "$DATA/last-user"; chown greeter:greeter "$DATA/last-user"
fi

# 3. greetd config (previous one kept as .bak)
CFG=/etc/greetd/config.toml
want='[terminal]
vt = 1

[default_session]
command = "env IRIDIUM_GREETER_DATA='"$DATA"' HOME='"$DATA"'/home start-hyprland -- -c '"$APP"'/hyprland.lua"
user = "greeter"'
if [ "$(cat "$CFG" 2>/dev/null)" != "$want" ]; then
    [ -f "$CFG" ] && cp -f "$CFG" "$CFG.bak"
    printf '%s\n' "$want" > "$CFG"
fi

# 4. unlock gnome-keyring at login, like the sddm PAM stack did
PAM=/etc/pam.d/greetd
if [ -f "$PAM" ] && ! grep -q pam_gnome_keyring "$PAM"; then
    cp -f "$PAM" "$PAM.bak"
    sed -i '/^auth[[:space:]]\+include[[:space:]]\+system-local-login/a -auth       optional     pam_gnome_keyring.so' "$PAM"
    sed -i '/^session[[:space:]]\+include[[:space:]]\+system-local-login/a -session    optional     pam_gnome_keyring.so auto_start' "$PAM"
    printf '%s\n' '-password   optional     pam_gnome_keyring.so use_authtok' >> "$PAM"
fi

echo "iridium greeter installed in $APP"
if (( ENABLE )); then
    cur=$(systemctl show -p Id --value display-manager.service 2>/dev/null || true)
    if [ -n "$cur" ] && [ "$cur" != "greetd.service" ] && [ "$cur" != "display-manager.service" ]; then systemctl disable "$cur"; fi
    systemctl enable greetd
    echo "greetd enabled: it takes over at the next boot (your current session is untouched)."
    echo "Undo: sudo systemctl disable greetd && sudo systemctl enable ${cur%.service}"
fi
