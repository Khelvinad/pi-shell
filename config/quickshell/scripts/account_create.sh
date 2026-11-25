#!/usr/bin/env bash
# Creates an account as root (pkexec), password on stdin; inject=1 copies the caller's shell setup
set -u
umask 022
export LC_ALL=C
NAME="${1:-}" REAL="${2:-}" ADMIN="${3:-0}" INJECT="${4:-0}" AVATAR="${5:-}"
CONFIGS=(quickshell hypr cava fastfetch kitty MangoHud matugen pipewire yazi)
GREETER="${IRIDIUM_GREETER_DATA:-/var/lib/iridium-greeter}"
step() { echo "STEP $1"; }
warn() { echo "WARN $*"; }
die() { echo "ERR $1 ${*:2}"; exit 1; }

[ "$(id -u)" -eq 0 ] || die root "not root"
[[ "$NAME" =~ ^[a-z_][a-z0-9_-]{0,31}$ ]] || die name "invalid user name"
[[ "$REAL" != *[:,$'\n']* ]] || die real "invalid name"
getent passwd "$NAME" >/dev/null && die exists "user exists"
getent group "$NAME" >/dev/null && die exists "group exists"
IFS= read -r PW || true
[ -n "$PW" ] || die password "empty password"
SRC_USER=$(getent passwd "${PKEXEC_UID:-${SUDO_UID:-}}" | cut -d: -f1)
SH=$(getent passwd "$SRC_USER" | cut -d: -f6)
[ "$INJECT" = 1 ] && { [ -n "$SRC_USER" ] && [ -d "$SH" ] || die source "no source user"; }

step user
GROUPS_ADD=""
if [ "$ADMIN" = 1 ]; then
    for g in wheel sudo; do getent group "$g" >/dev/null && { GROUPS_ADD=$g; break; }; done
    [ -n "$GROUPS_ADD" ] || die admin "no wheel/sudo group"
fi
if [ "$INJECT" = 1 ]; then  # infinite desktop (raw input) + ddcutil, as install.sh does
    for g in input i2c; do getent group "$g" >/dev/null && GROUPS_ADD="${GROUPS_ADD:+$GROUPS_ADD,}$g"; done
fi
useradd -m -U -s /bin/bash -c "$REAL" ${GROUPS_ADD:+-G "$GROUPS_ADD"} -- "$NAME" 2>&1 | sed 's/^/WARN /'
getent passwd "$NAME" >/dev/null || die useradd "useradd failed"
H=$(getent passwd "$NAME" | cut -d: -f6)
GRP=$(id -gn "$NAME")

step password
if ! printf '%s:%s\n' "$NAME" "$PW" | chpasswd 2>/dev/null; then
    userdel -r -- "$NAME" >/dev/null 2>&1
    die password "chpasswd failed"
fi
unset PW

as_user() { runuser -u "$NAME" -- env HOME="$H" "$@"; }

step folders
command -v xdg-user-dirs-update >/dev/null && as_user xdg-user-dirs-update >/dev/null 2>&1
PICS=$(as_user xdg-user-dir PICTURES 2>/dev/null); [ -n "$PICS" ] && [ "$PICS" != "$H" ] || PICS="$H/Pictures"
VIDS=$(as_user xdg-user-dir VIDEOS 2>/dev/null); [ -n "$VIDS" ] && [ "$VIDS" != "$H" ] || VIDS="$H/Videos"
as_user mkdir -p "$H/Wallpapers" "$PICS/Screenshots" "$VIDS/Recordings" "$H/.config" \
    "$H/.cache/wal" "$H/.cache/wallpaper-selector" "$H/.cache/mangohud-logs" || warn folders

step avatar
install -d -m 755 "$GREETER" "$GREETER/users"
install -d -o "$NAME" -g "$GRP" -m 755 "$GREETER/users/$NAME"
if [ -n "$AVATAR" ] && [ -f "$AVATAR" ]; then
    install -o "$NAME" -g "$GRP" -m 644 -- "$AVATAR" "$H/.face" || warn avatar
    if magick "$AVATAR[0]" -resize '256x256^' -gravity center -extent 256x256 "png:$GREETER/users/$NAME/avatar" 2>/dev/null; then
        chown "$NAME:$GRP" "$GREETER/users/$NAME/avatar"; chmod 644 "$GREETER/users/$NAME/avatar"
    else warn avatar; fi
fi

[ "$INJECT" = 1 ] || { echo DONE; exit 0; }

step shell
D="$H/dotfiles"
EXCL=(--exclude=.git --exclude=__pycache__ --exclude='*.pyc' --exclude='*.bak' --exclude='*.save'
      --exclude='*.swp' --exclude='*~' --exclude='hyprland.lua.*' --exclude='config.backup' --exclude='config (copy 1)'
      --exclude=/app_usage.json --exclude=/calendar-events.json --exclude=/fm-prefs.json --exclude=/gallery-prefs.json
      --exclude=/text-editor.json --exclude=/wallpaper-profiles.json --exclude=/interfaz.qml --exclude=/ui-sounds/shell.qml
      --exclude=/scripts/MusicPlayer.qml --exclude=/scripts/LyricSync.qml)
mkdir -p "$D/config" "$D/home"
REPO=$(dirname "$(dirname "$(readlink -f "$SH/.config/quickshell")")")
if [ -f "$REPO/install.sh" ]; then
    for f in install.sh bootstrap.sh README.md LICENSE .gitignore packages system; do
        [ -e "$REPO/$f" ] && cp -a -- "$REPO/$f" "$D/"
    done
fi
for c in "${CONFIGS[@]}"; do
    src=$(readlink -f "$SH/.config/$c")
    [ -d "$src" ] || { warn "missing $c"; continue; }
    rsync -a --copy-links --delete "${EXCL[@]}" -- "$src/" "$D/config/$c/" || warn "copy $c"
done
if [ -f "$SH/.bashrc" ]; then cp -L -- "$SH/.bashrc" "$D/home/.bashrc" || warn bashrc; fi

step paths
# Absolute paths into the source home now point into the new one
rewrite() { grep -rlIZ --fixed-strings -- "$SH/" "$@" 2>/dev/null | xargs -0 -r sed -i "s#$SH/#$H/#g"; }
rewrite "$D"
# Small files outside the copied trees that a config references (e.g. fastfetch's logo)
grep -rhoI -- "$H/[^\"' )]*" "$D" 2>/dev/null | sort -u | while IFS= read -r p; do
    [ -e "$p" ] && continue
    s="$SH/${p#"$H/"}"
    case "${p#"$H/"}" in .*|Wallpapers/*|Pictures/*|Videos/*|Music/*|Documents/*|Downloads/*) continue ;; esac
    [ -f "$s" ] && [ "$(stat -c %s "$s")" -le 1048576 ] || continue
    install -D -m 644 -- "$s" "$p" && rewrite "$p"
done

step links
for c in "${CONFIGS[@]}"; do
    [ -d "$D/config/$c" ] || continue
    rm -rf -- "${H:?}/.config/$c"
    ln -s "$D/config/$c" "$H/.config/$c"
done
if [ -f "$D/home/.bashrc" ]; then rm -f -- "$H/.bashrc"; ln -s "$D/home/.bashrc" "$H/.bashrc"; fi

step theme
# The current colors, so the first login already looks like the source session
if [ -d "$SH/.cache/wal" ]; then
    rsync -a --copy-links -- "$SH/.cache/wal/" "$H/.cache/wal/" && rewrite "$H/.cache/wal"
fi

chown -hR "$NAME:$GRP" "$H"
chmod 700 "$H"
echo DONE
