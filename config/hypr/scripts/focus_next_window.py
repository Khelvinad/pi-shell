#!/usr/bin/env python3
"""Cycle focus between windows on the active workspace.

Usage: focus_next_window.py [next|prev]
"""

import sys
import os
import subprocess

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, SCRIPT_DIR)
from hypr_ipc import hyprctl_json, dispatch


def main() -> None:
    direction = sys.argv[1] if len(sys.argv) > 1 else "next"
    step = -1 if direction == "prev" else 1

    active = hyprctl_json(["activewindow"]) or {}
    clients = hyprctl_json(["clients"]) or []
    ws = active.get("workspace", {}).get("id")

    windows = [
        w for w in clients
        if w.get("mapped") and not w.get("hidden")
        and (ws is None or w.get("workspace", {}).get("id") == ws)
    ]
    if not windows:
        return

    addresses = [w.get("address") for w in windows if w.get("address")]
    if not addresses:
        return

    current = active.get("address")
    if current not in addresses:
        target = addresses[0]
    else:
        target = addresses[(addresses.index(current) + step) % len(addresses)]

    # Same camera pan as clicking a window in the Super+grave switcher:
    # center the target and slide the other floating windows with it.
    subprocess.run(
        [sys.executable, os.path.join(SCRIPT_DIR, "switcher_pan.py"), target],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    # Raise it above the other floating windows in the workspace.
    dispatch(f'hl.dsp.window.alter_zorder({{ mode = "top", window = "address:{target}" }})')


if __name__ == "__main__":
    main()
