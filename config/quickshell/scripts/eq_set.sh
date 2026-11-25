#!/usr/bin/env bash
# Sets the 8 band gains (dB) of the qs_eq PipeWire filter live, without moving streams. Usage: g0 .. g7
[ $# -eq 8 ] || { echo "usage: eq_set.sh g0..g7" >&2; exit 2; }
# One-time migration away from EasyEffects (older versions of the shell used it)
if pgrep -x easyeffects >/dev/null 2>&1; then
  if [ "$(pactl get-default-sink 2>/dev/null)" = easyeffects_sink ]; then
    hw=$(pactl list short sinks 2>/dev/null | cut -f2 | grep -vE '^(easyeffects|qs_eq)' | head -1)
    [ -n "$hw" ] && pactl set-default-sink "$hw"
  fi
  easyeffects -q >/dev/null 2>&1
fi
rm -f "$HOME/.cache/qs-eq-hw-sink" "$HOME/.cache/qs-eq-hw-sink-name"
id=""
for i in 1 2 3 4 5 6 7 8 9 10; do
  id=$(pw-dump 2>/dev/null | jq -r '.[] | select(.type=="PipeWire:Interface:Node" and .info.props."node.name"=="qs_eq") | .id' | head -1)
  [ -n "$id" ] && break
  sleep 0.5          # pipewire may still be starting at login
done
[ -n "$id" ] || { echo "qs_eq filter not loaded (restart pipewire after installing 90-qs-eq.conf)" >&2; exit 1; }
p=""; b=0
for g in "$@"; do p="$p \"eq$b:Gain\" $g"; b=$((b + 1)); done
exec pw-cli set-param "$id" Props "{ params = [$p ] }" >/dev/null
