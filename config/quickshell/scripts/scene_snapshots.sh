#!/bin/bash
# Creates the missing shape-scene snapshots in ~/Wallpapers at the largest monitor size
D="$HOME/Wallpapers"; mkdir -p "$D"
QML=$(command -v qml6 || command -v qml || echo /usr/lib/qt6/bin/qml)
SNAP="$(dirname "$(readlink -f "$0")")/../scenes/SceneSnapshot.qml"
read -r W H < <(hyprctl monitors -j 2>/dev/null | jq -r '[.[] | select(.disabled==false) | {w: (.width / .scale | floor), h: (.height / .scale | floor)}] | max_by(.w * .h) // {w:1920,h:1080} | "\(.w) \(.h)"')
[ -n "$W" ] || { W=1920; H=1080; }
# rendered at 2x and box-filtered down when ImageMagick is there: the software renderer has no anti-aliasing
SS=1; command -v magick >/dev/null && SS=2
for s in "$@"; do
  id="${s%%:*}"; file="${s#*:}"
  [ -f "$D/$file" ] && [ "$FORCE" != 1 ] && continue
  QT_QPA_PLATFORM=offscreen timeout 120 "$QML" "$SNAP" -- "$id" $((W * SS)) $((H * SS)) "$D/.$file.tmp.png" >/dev/null 2>&1 \
    && { [ "$SS" = 1 ] || magick "$D/.$file.tmp.png" -filter Box -resize "${W}x${H}!" "$D/.$file.tmp.png"; } \
    && mv -f "$D/.$file.tmp.png" "$D/$file" && echo "made $file"
  rm -f "$D/.$file.tmp.png"
done
