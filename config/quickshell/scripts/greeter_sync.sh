#!/usr/bin/env bash
# Writes this session's greeter theme (stdin JSON) + assets; $1 = wallpaper still; no-op without greeter
D="/var/lib/iridium-greeter/users/$USER"
[ -d "$D" ] && [ -w "$D" ] || exit 0
umask 022
cat > "$D/.theme.json.tmp" && mv -f "$D/.theme.json.tmp" "$D/theme.json"
for f in monitors.lua keyboard.lua; do
  src="$HOME/.config/hypr/$f"
  if [ -f "$src" ]; then cmp -s "$src" "$D/$f" || cp -f "$src" "$D/$f"; else rm -f "$D/$f"; fi
done
if [ -f "$HOME/.face" ]; then
  cmp -s "$HOME/.face" "$D/avatar" || magick "$HOME/.face[0]" -resize 256x256^ -gravity center -extent 256x256 "png:$D/.avatar.tmp" 2>/dev/null \
    && mv -f "$D/.avatar.tmp" "$D/avatar"
else
  rm -f "$D/avatar"
fi
WP="$1"
if [ -n "$WP" ] && [ -f "$WP" ]; then
  # Pre-scaled to the largest monitor so the greeter decodes a small JPEG, not a 4K PNG
  read -r W H < <(hyprctl monitors -j 2>/dev/null | jq -r '[.[] | select(.disabled==false) | {w: .width, h: .height}] | max_by(.w * .h) // {w:1920,h:1080} | "\(.w) \(.h)"' 2>/dev/null)
  [ -n "$W" ] || { W=1920; H=1080; }
  key="$WP|$(stat -c %Y "$WP")|${W}x$H"
  if [ "$(cat "$D/wallpaper.src" 2>/dev/null)" != "$key" ]; then
    magick "$WP[0]" -resize "${W}x${H}^" -gravity center -extent "${W}x${H}" -quality 90 "jpg:$D/.wallpaper.tmp" \
      && mv -f "$D/.wallpaper.tmp" "$D/wallpaper.jpg" && printf '%s' "$key" > "$D/wallpaper.src"
  fi
fi
exit 0
