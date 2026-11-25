#!/usr/bin/env python3
"""
focus_window_from_taskbar.py
Usage: python3 focus_window_from_taskbar.py <address>

Called when a window is clicked in the Quickshell taskbar. A floating window is
centered by panning every floating window of its workspace (like
navigate_windows.py pan_to_window()); a tiled one is just focused.

The mouse is put back where it was afterwards with hl.dsp.cursor.move(),
because Hyprland warps it to the focused window (cursor:no_warps didn't help).

"""

import sys
import os
import socket

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hypr_ipc import (hyprctl_json, move_window_exact_lua, batch, focus_window,
                       dispatch, desktop_lock, noanim_lock, move_windows_instant,
                       _load_peek_state, _save_peek_state)
RUNTIME_DIR = os.environ.get("XDG_RUNTIME_DIR") or "/tmp"  # per-user; /tmp is shared between users


# Same socket as infinite_desktop_core.py and navigate_windows.py: Quickshell pans
# the wallpaper and widgets in parallax with it (ignored when parallax is off).
PARALLAX_SOCK = os.path.join(RUNTIME_DIR, "qs-parallax.sock")


def notify_parallax(dx, dy):
    if dx == 0 and dy == 0:
        return
    try:
        s = socket.socket(socket.AF_UNIX, socket.SOCK_DGRAM)
        s.setblocking(False)
        s.sendto(f"{dx} {dy}".encode(), PARALLAX_SOCK)
        s.close()
    except OSError:
        pass


def get_monitor_center():
    monitors = hyprctl_json(["monitors"]) or []
    for m in monitors:
        if m.get("focused"):
            return m["x"] + m["width"] // 2, m["y"] + m["height"] // 2
    return 960, 540


def cursor_move_lua(x, y):
    return f'hl.dsp.cursor.move({{ x = {int(x)}, y = {int(y)} }})'


def get_cursor_pos():
    pos = hyprctl_json(["cursorpos"])
    if not pos:
        return None
    return pos.get("x"), pos.get("y")


def restore_cursor_pos(pos):
    if pos is None:
        return
    x, y = pos
    dispatch(cursor_move_lua(x, y))


def do_focus_holding_cursor(address, exprs=None, after_pan=None):
    """Runs the pan (if any) and focus_window, then puts the mouse back. Synchronous on
    purpose so the restore lands after Hyprland's own warp. after_pan runs right
    after the batch so the parallax starts together with the windows.
    """
    saved_pos = get_cursor_pos()
    try:
        if exprs:
            batch(exprs)
        if after_pan:
            after_pan()
        focus_window(address)
    finally:
        restore_cursor_pos(saved_pos)


def resolve_positions(windows):
    """Real position of each window for the pan: a window peeked into a corner by
    peek_window.py uses its saved original position, and that peek record is
    cancelled (one state file read/write for all windows). Otherwise the pan came
    out too short and a later restore() undid the centering.
    """
    state = _load_peek_state()
    changed = False
    positions = {}
    peeked = []
    for w in windows:
        addr = w["address"]
        orig = state.pop(addr, None)
        if orig is not None:
            changed = True
            positions[addr] = (orig["x"], orig["y"])
            if (orig["x"], orig["y"]) != (w["at"][0], w["at"][1]):
                peeked.append(addr)
        else:
            positions[addr] = (w["at"][0], w["at"][1])
    if changed:
        _save_peek_state(state)
    return positions, peeked


def main():
    if len(sys.argv) < 2 or not sys.argv[1]:
        sys.exit(1)

    address = sys.argv[1]

    # The whole read, compute, move, focus cycle holds the lock shared with
    # peek_window.py, so a half-applied restore() from an earlier hover can't be read.
    # noanim_lock first, same order as peek_window.py peek-instant.
    with noanim_lock(), desktop_lock():
        clients = hyprctl_json(["clients"]) or []
        target = next((w for w in clients if w.get("address") == address), None)

        if not target or not target.get("floating"):
            do_focus_holding_cursor(address)
            return

        ws_id = target.get("workspace", {}).get("id")
        floating = [
            w for w in clients
            if w.get("floating") and w.get("workspace", {}).get("id") == ws_id
        ]

        positions, peeked = resolve_positions(floating)

        # A peeked window waits in a screen corner; animating from there would look like
        # a jerk, so it jumps back to its real (offscreen) spot first and slides with the rest.
        move_windows_instant([(positions[a][0], positions[a][1], a) for a in peeked])

        center_x, center_y = get_monitor_center()
        tx0, ty0 = positions[target["address"]]
        tx = tx0 + target["size"][0] // 2
        ty = ty0 + target["size"][1] // 2
        dx = center_x - tx
        dy = center_y - ty

        exprs = [
            move_window_exact_lua(int(positions[w["address"]][0] + dx),
                                   int(positions[w["address"]][1] + dy),
                                   w["address"])
            for w in floating
        ]

        # Only on the visible workspace: otherwise Quickshell could apply the delta to the
        # workspace being left.
        active_ws = (hyprctl_json(["activeworkspace"]) or {}).get("id")
        same_ws = active_ws == ws_id

        do_focus_holding_cursor(address, exprs,
                                (lambda: notify_parallax(dx, dy)) if same_ws else None)


if __name__ == "__main__":
    main()