#!/bin/bash
# Force "Broadcast RGB" = Full on every connector that exposes it.
# Linux 7.3 added this property to amdgpu with "Automatic" as default, which sends 1080p and other
# CEA (TV) modes as limited range 16-235; PC monitors read it as full range -> grey blacks / milky
# veil. Hyprland/aquamarine don't set it, so we set it at boot, before the greeter takes the GPU.
# The kernel keeps the value while the compositor runs.
set -u
for i in $(seq 1 50); do ls /dev/dri/card* >/dev/null 2>&1 && break; sleep 0.1; done
for card in /dev/dri/card*; do
    drv=$(basename "$(readlink -f /sys/class/drm/$(basename "$card")/device/driver)")
    [ -n "$drv" ] || continue
    # "<connector id> ... \n ... <prop id> Broadcast RGB:" pairs from modetest
    modetest -M "$drv" -c 2>/dev/null | awk '
        /^[0-9]+[ \t]+[0-9]+[ \t]+(connected|disconnected)/ { conn = $1 }
        /Broadcast RGB:/ { print conn, $1 }' |
    while read -r conn prop; do
        enums=$(modetest -M "$drv" -c 2>/dev/null | awk -v p="$prop" '$1==p && /Broadcast RGB/ {f=1; next} f && /enums:/ {print; exit}')
        full=$(echo "$enums" | grep -o 'Full=[0-9]*' | cut -d= -f2)
        [ -n "$full" ] || continue
        proptest -M "$drv" "$conn" connector "$prop" "$full" >/dev/null 2>&1 \
            && echo "connector $conn: Broadcast RGB -> Full" \
            || echo "connector $conn: could not set Broadcast RGB" >&2
    done
done
exit 0
