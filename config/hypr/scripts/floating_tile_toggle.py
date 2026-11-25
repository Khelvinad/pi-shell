#!/usr/bin/env python3
"""
floating_tile_toggle.py
Super+D: toggles the active workspace between tiled and floating.

Going back to floating: if the set of tiled windows is the same one whose
floating geometry was saved, each window gets its saved position/size back.
If windows joined or left since then (e.g. auto_layout_mode.py opened new ones
tiled), the saved geometry is discarded and every window keeps its current
tiled geometry, so they stay arranged relative to each other.

Going to tiled: dwindle and master insert each window next to the focused one,
and in master the first tiled window becomes the master. So windows are focused
and toggled in a chosen order:
  - master: the window closest to the master side goes first, the rest are
    sorted along the other axis for the stack (see MASTER_STACK_REVERSE).
  - dwindle: reading order (rows, then left to right) or a nearest-neighbour
    chain, see DWINDLE_ORDER_STRATEGY.

Usage: python3 floating_tile_toggle.py (bound in hyprland.lua)

"""

import subprocess
import json
import sys
import os
import fcntl

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hypr_ipc import (hyprctl_json, toggle_floating_lua, move_window_exact_lua,
                       resize_window_exact_lua, focus_window_lua, move_window_tiled_lua,
                       batch, desktop_lock)
RUNTIME_DIR = os.environ.get("XDG_RUNTIME_DIR") or "/tmp"  # per-user; /tmp is shared between users

LOCK_FILE  = os.path.join(RUNTIME_DIR, "floating_tile_toggle.lock")
STATE_FILE = os.path.join(RUNTIME_DIR, "floating_tile_state.json")

# Quickshell canvas mode (CanvasMode.qml): the real windows are parked in a corner
# and you see thumbnails. With the canvas active, Quickshell is told first (it
# freezes captures and saves its geometry) and the canvas geometry from
# CANVAS_GEO_FILE is used instead of the real at/size.
CANVAS_STATE_FILE = os.path.join(RUNTIME_DIR, "qs_canvas_mode")
CANVAS_GEO_FILE   = os.path.join(RUNTIME_DIR, "qs_canvas_geo.json")

def canvas_active():
    return os.path.exists(CANVAS_STATE_FILE)

def canvas_prepare():
    try:
        subprocess.run(["qs", "ipc", "call", "canvas", "prepareLayout"],
                       capture_output=True, timeout=2)
    except Exception:
        pass

def apply_canvas_geometry(windows):
    """Returns copies with at/size replaced by the canvas geometry; doesn't call hyprctl."""
    try:
        with open(CANVAS_GEO_FILE) as f:
            geo = json.load(f)
    except Exception:
        return windows
    out = []
    for w in windows:
        g = geo.get(w["address"])
        if g:
            w = dict(w)
            w["at"] = [g[0], g[1]]
            w["size"] = [g[2], g[3]]
        out.append(w)
    return out


def _ts():
    import time
    return time.strftime("%H:%M:%S", time.localtime()) + f".{int(time.time()*1000)%1000:03d}"

_orig_print = print
def print(*args, **kwargs):
    _orig_print(f"[{_ts()}]", *args, **kwargs)


# State

def load_state():
    try:
        with open(STATE_FILE) as f:
            return json.load(f)
    except Exception:
        return {}

def save_state(state):
    with open(STATE_FILE, "w") as f:
        json.dump(state, f, indent=2)

def clear_state(workspace_id):
    state = load_state()
    state.pop(str(workspace_id), None)
    save_state(state)


# Set to True if the master stack comes out reversed (depends on master:new_on_top).
MASTER_STACK_REVERSE = False


# Active layout detection

def get_current_layout():
    info = hyprctl_json(["getoption", "general:layout"]) or {}
    return (info.get("str") or "dwindle").strip().lower()

def get_master_orientation():
    info = hyprctl_json(["getoption", "master:orientation"]) or {}
    return (info.get("str") or "left").strip().lower()


# Insertion order for dwindle

def _center(w):
    return (w["at"][0] + w["size"][0] / 2.0, w["at"][1] + w["size"][1] / 2.0)

def _dist2(a, b):
    return (a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2

# "reading" (rows by Y, left to right in each row) or "proximity" (nearest-neighbour chain)
DWINDLE_ORDER_STRATEGY = "reading"

# How close two window centers must be in Y to share a row, as a fraction of the average height
DWINDLE_ROW_TOLERANCE_FRAC = 0.6


def order_by_proximity(windows):
    """Greedy nearest-neighbour chain starting at the top-left window."""
    if not windows:
        return []
    remaining = list(windows)
    remaining.sort(key=lambda w: (_center(w)[0], _center(w)[1]))
    ordered = [remaining.pop(0)]
    while remaining:
        last_c = _center(ordered[-1])
        idx = min(range(len(remaining)), key=lambda i: _dist2(last_c, _center(remaining[i])))
        ordered.append(remaining.pop(idx))
    return ordered


def order_by_reading(windows, row_tolerance_frac=DWINDLE_ROW_TOLERANCE_FRAC):
    """Groups windows into rows by center Y, rows top to bottom, each row left to right."""
    if not windows:
        return []
    if len(windows) == 1:
        return list(windows)

    heights = [w["size"][1] for w in windows if w["size"][1] > 0]
    avg_h = (sum(heights) / len(heights)) if heights else 100
    threshold = avg_h * row_tolerance_frac

    rows = []
    for w in sorted(windows, key=lambda w: _center(w)[1]):
        cy = _center(w)[1]
        for row in rows:
            row_avg_y = row["y_sum"] / len(row["members"])
            if abs(cy - row_avg_y) <= threshold:
                row["members"].append(w)
                row["y_sum"] += cy
                break
        else:
            rows.append({"members": [w], "y_sum": cy})

    rows.sort(key=lambda row: row["y_sum"] / len(row["members"]))

    ordered = []
    for row in rows:
        row["members"].sort(key=lambda w: _center(w)[0])
        ordered.extend(row["members"])
    return ordered


def order_for_dwindle(windows):
    if DWINDLE_ORDER_STRATEGY == "proximity":
        return order_by_proximity(windows)
    return order_by_reading(windows)


# Optional dwindle correction pass: compares the real order with the wanted one
# and fixes it with directional swaps (hl.dsp.window.move).

DWINDLE_CORRECTION_PASS = False  # off: the extra hyprctl round trips made Super+D feel slow
# Swap cap so a layout that doesn't converge can't loop (n*(n-1), bubble sort bound).

def _swap_direction(w_from, w_to):
    """Direction (l/r/u/d) to move w_from towards w_to."""
    ca, cb = _center(w_from), _center(w_to)
    dx, dy = cb[0] - ca[0], cb[1] - ca[1]
    if abs(dx) >= abs(dy):
        return "r" if dx > 0 else "l"
    return "d" if dy > 0 else "u"

def correct_dwindle_order(workspace_id, desired_addrs):
    """desired_addrs: addresses in the wanted order. Re-reads the real state after
    every swap, since one swap can change more of the dwindle tree than expected.
    """
    desired_index = {addr: i for i, addr in enumerate(desired_addrs)}
    n = len(desired_addrs)
    max_swaps = n * (n - 1)

    for _ in range(max_swaps):
        tiled = get_tiled_windows(workspace_id)
        actual = order_by_reading([w for w in tiled if w["address"] in desired_index])
        actual_addrs = [w["address"] for w in actual]

        swapped = False
        for i in range(len(actual) - 1):
            a_addr, b_addr = actual_addrs[i], actual_addrs[i + 1]
            if desired_index[a_addr] > desired_index[b_addr]:
                wa, wb = actual[i], actual[i + 1]
                direction = _swap_direction(wa, wb)
                batch([focus_window_lua(a_addr), move_window_tiled_lua(direction)], timeout=3)
                swapped = True
                break  # re-read real positions before comparing again

        if not swapped:
            print(f"  orden de dwindle corregido y consistente ({len(actual_addrs)} ventanas)")
            return
    print(f"  aviso: se llego al tope de {max_swaps} intercambios sin converger del todo, "
          f"revisar el resultado visual")


# Master: the window closest to the master side goes first, the rest are sorted for the stack.

def order_for_master(windows, orientation):
    if len(windows) <= 1:
        return list(windows)

    cx = lambda w: _center(w)[0]
    cy = lambda w: _center(w)[1]

    if orientation in ("right",):
        master_key, master_reverse = cx, True  # master on the right: rightmost first
        stack_key = cy  # stack top to bottom
    elif orientation in ("top",):
        master_key, master_reverse = cy, False  # master on top: topmost first
        stack_key = cx  # stack left to right
    elif orientation in ("bottom",):
        master_key, master_reverse = cy, True  # master at the bottom: bottommost first
        stack_key = cx
    else:  # "left" (Hyprland default), "center" approximated
        master_key, master_reverse = cx, False  # master on the left: leftmost first
        stack_key = cy

    by_master_side = sorted(windows, key=master_key, reverse=master_reverse)
    master_w = by_master_side[0]
    stack_ws = [w for w in windows if w is not master_w]
    stack_ws.sort(key=stack_key, reverse=MASTER_STACK_REVERSE)

    return [master_w] + stack_ws


# Main logic

def get_active_workspace():
    ws = hyprctl_json(["activeworkspace"])
    return ws["id"] if ws else None

def get_floating_windows(workspace_id):
    clients = hyprctl_json(["clients"]) or []
    return [
        w for w in clients
        if w.get("floating") and w.get("workspace", {}).get("id") == workspace_id
    ]

def get_tiled_windows(workspace_id):
    """Every tiled window on the workspace, whoever tiled it."""
    clients = hyprctl_json(["clients"]) or []
    return [
        w for w in clients
        if not w.get("floating")
        and w.get("workspace", {}).get("id") == workspace_id
    ]

def tile_floating_windows(workspace_id):
    """Saves the current geometry and tiles every floating window on the workspace.
    Read, decide and batch all happen inside desktop_lock so it can't race
    auto_layout_mode.py.
    """
    with desktop_lock():
        windows = get_floating_windows(workspace_id)
        if not windows:
            print("No hay ventanas flotantes en el workspace activo.")
            return False
        if canvas_active():
            windows = apply_canvas_geometry(windows)

        positions = {}
        for w in windows:
            positions[w["address"]] = {
                "x": w["at"][0],
                "y": w["at"][1],
                "w": w["size"][0],
                "h": w["size"][1],
                "class": w.get("class", ""),
                "title": w.get("title", ""),
            }

        state = load_state()
        state[str(workspace_id)] = positions
        save_state(state)

        # Insertion order for the active layout; each window is focused right before its toggle.
        layout = get_current_layout()
        if layout == "master":
            orientation = get_master_orientation()
            ordered = order_for_master(windows, orientation)
            print(f"Layout master (orientation={orientation}). Tileando en orden: "
                  + " -> ".join(w.get("class") or w["address"] for w in ordered))
        else:
            ordered = order_for_dwindle(windows)
            print(f"Layout {layout} (orden={DWINDLE_ORDER_STRATEGY}). Guardadas {len(positions)} ventanas. "
                  f"Tileando en orden: " + " -> ".join(w.get("class") or w["address"] for w in ordered))

        exprs = []
        for w in ordered:
            exprs.append(focus_window_lua(w["address"]))
            exprs.append(toggle_floating_lua(w["address"]))
        batch(exprs, timeout=5)

        if layout != "master" and DWINDLE_CORRECTION_PASS and len(ordered) > 1:
            correct_dwindle_order(workspace_id, [w["address"] for w in ordered])

        return True


def restore_floating_windows(workspace_id):
    """Floats every tiled window on the workspace, restoring the saved geometry or
    keeping the current one (see the module docstring).
    """
    with desktop_lock():
        state = load_state()
        saved_positions = state.get(str(workspace_id), {})

        tiled = get_tiled_windows(workspace_id)

        if not tiled:
            print("No hay ventanas en mosaico para restaurar.")
            clear_state(workspace_id)
            return False

        tiled_addrs = {w["address"] for w in tiled}
        saved_addrs = set(saved_positions.keys())
        layout_changed = tiled_addrs != saved_addrs

        if layout_changed and saved_addrs:
            print(f"El conjunto de ventanas en mosaico cambio desde el ultimo guardado "
                  f"(guardadas: {len(saved_addrs)}, ahora: {len(tiled_addrs)}) -> "
                  f"consolidando geometria actual para todas, se descarta lo guardado.")
        positions = {} if layout_changed else saved_positions

        con_posicion = sum(1 for w in tiled if w["address"] in positions)
        print(f"Restaurando {len(tiled)} ventanas a flotante "
              f"({con_posicion} con posicion original, {len(tiled) - con_posicion} "
              f"consolidando su geometria de mosaico)...")

        # Step 1: float them all in one batch
        toggle_exprs = [toggle_floating_lua(w["address"]) for w in tiled]
        batch(toggle_exprs, timeout=5)

        if canvas_active():
            # In canvas mode Quickshell restores position and size: moving windows to canvas
            # coordinates could push them off every monitor and freeze their thumbnails.
            clear_state(workspace_id)
            return True

        # Step 2: resize, then move, in two separate batches so the final position is
        # exact even if resize anchors at the window center.
        resize_exprs = []
        move_exprs = []
        for w in tiled:
            addr = w["address"]
            pos = positions.get(addr)
            if pos:
                x, y = pos["x"], pos["y"]
                w2, h2 = pos.get("w"), pos.get("h")
                origen = "original"
            else:
                x, y = w["at"][0], w["at"][1]
                w2, h2 = w["size"][0], w["size"][1]
                origen = "mosaico"
            if w2 and h2:
                resize_exprs.append(resize_window_exact_lua(w2, h2, addr))
            move_exprs.append(move_window_exact_lua(x, y, addr))
            print(f"  {pos.get('class', addr) if pos else w.get('class', addr)} "
                  f"-> ({x}, {y}) [{w2}x{h2}] ({origen})")

        if resize_exprs:
            batch(resize_exprs, timeout=5)
        if move_exprs:
            batch(move_exprs, timeout=5)

        clear_state(workspace_id)
        return True


def main():
    # Lock file: exit quietly if another instance is running
    lock_fd = open(LOCK_FILE, "w")
    try:
        fcntl.flock(lock_fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        print("Otra instancia ya está corriendo, ignorando.")
        sys.exit(0)

    try:
        workspace_id = get_active_workspace()
        if workspace_id is None:
            print("Error: no se pudo obtener el workspace activo.")
            sys.exit(1)

        # Direction comes from the workspace as it is now: any floating window means
        # tile them, otherwise float the tiled ones.
        floating = get_floating_windows(workspace_id)
        if canvas_active() and (floating or get_tiled_windows(workspace_id)):
            canvas_prepare()
        if floating:
            tile_floating_windows(workspace_id)
        else:
            tiled = get_tiled_windows(workspace_id)
            if tiled:
                restore_floating_windows(workspace_id)
            else:
                print("No hay ventanas en el workspace activo.")
    finally:
        fcntl.flock(lock_fd, fcntl.LOCK_UN)
        lock_fd.close()

if __name__ == "__main__":
    main()