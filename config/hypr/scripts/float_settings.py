#!/usr/bin/env python3
"""Keep the shell Settings window floating, including reused windows."""
import time
from hypr_ipc import hyprctl_json, dispatch, resize_window_exact, move_window_exact
for attempt in range(50):
    clients = hyprctl_json(['clients']) or []
    settings = next((c for c in clients if c.get('class') == 'org.quickshell' and c.get('title') == 'Iridum Settings'), None)
    if settings:
        if not settings.get('floating'):
            address = settings['address']
            dispatch(f'hl.dsp.window.float({{action="set",window="address:{address}"}})')
            monitors = hyprctl_json(['monitors']) or []
            monitor = next((m for m in monitors if m['id'] == settings['monitor']), None)
            if monitor:
                width, height = monitor['width']/monitor['scale'], monitor['height']/monitor['scale']
                w, h = min(1100, width-80), min(800, height-120)
                resize_window_exact(w,h,address)
                move_window_exact(monitor['x']+(width-w)/2,monitor['y']+(height-h)/2,address)
        break
    time.sleep(0.1)
