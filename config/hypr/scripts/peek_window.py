#!/usr/bin/env python3
"""
peek_window.py

Moves a floating window to the screen corner nearest to it, leaving a few pixels
inside the monitor, so the taskbar preview (ScreencopyView) keeps rendering it
even when the infinite desktop panned it offscreen. The corner follows the
window's quadrant, so the animation never crosses the middle of the desktop.

Usage:
    python3 peek_window.py peek <address>
    python3 peek_window.py peek-instant <address> [<address> ...]
    python3 peek_window.py restore <address>
    python3 peek_window.py cancel <address>
    python3 peek_window.py setpos <address> <x> <y>
    python3 peek_window.py declutter <address>

The original position is saved per address in $XDG_RUNTIME_DIR/qs_peek_state.json
and is never overwritten by a second peek before restore(). setpos writes it
directly (window map drags); declutter is peek without the visibility check
(clears the desktop while a widget is dragged).

"""
import sys
import os
import traceback
from datetime import datetime

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hypr_ipc import (hyprctl_json, move_window_exact, desktop_lock,
                       noanim_lock, move_windows_instant,
                       _load_peek_state as load_state,
                       _save_peek_state as save_state)
RUNTIME_DIR = os.environ.get("XDG_RUNTIME_DIR") or "/tmp"  # per-user; /tmp is shared between users

PEEK_MARGIN = 5  # px left inside the monitor at the corner
DEBUG_LOG = os.path.join(RUNTIME_DIR, "qs_peek_debug.log")


def log(msg):
    try:
        with open(DEBUG_LOG, "a") as f:
            f.write(f"[{datetime.now().isoformat(timespec='seconds')}] {msg}\n")
    except Exception:
        pass


def find_client(address):
    clients = hyprctl_json(["clients"]) or []
    norm = address.lower()
    for w in clients:
        if w.get("address", "").lower() == norm:
            return w
    return None


def get_focused_monitor(monitors):
    for m in monitors:
        if m.get("focused"):
            return m
    return monitors[0] if monitors else None


def rects_overlap(ax, ay, aw, ah, bx, by, bw, bh):
    return not (ax + aw <= bx or ax >= bx + bw or ay + ah <= by or ay >= by + bh)


def is_window_visible(win, monitors):
    """True if the window overlaps any monitor by at least 1 px (enough for the
    thumbnail to render), so there is nothing to peek.
    """
    wx, wy = win["at"][0], win["at"][1]
    ww, wh = win["size"][0], win["size"][1]
    for m in monitors:
        if rects_overlap(wx, wy, ww, wh, m["x"], m["y"], m["width"], m["height"]):
            return True
    return False


def compute_peek_target(win, mon):
    wx, wy = win["at"][0], win["at"][1]
    ww, wh = win["size"][0], win["size"][1]
    mx, my, mw, mh = mon["x"], mon["y"], mon["width"], mon["height"]

    wcx, wcy = wx + ww / 2, wy + wh / 2
    mcx, mcy = mx + mw / 2, my + mh / 2

    # Left half of the monitor goes to the left corner (only the window's right edge
    # stays PEEK_MARGIN px inside), and so on.
    if wcx < mcx:
        tx = mx + PEEK_MARGIN - ww
    else:
        tx = mx + mw - PEEK_MARGIN

    if wcy < mcy:
        ty = my + PEEK_MARGIN - wh
    else:
        ty = my + mh - PEEK_MARGIN

    return int(tx), int(ty)


def peek(address):
    log(f"--- peek({address}) ---")
    with desktop_lock():
        win = find_client(address)
        if not win:
            log("find_client: NO encontro la ventana (address no matcheo ninguna en 'hyprctl clients -j')")
            return
        log(f"find_client OK: floating={win.get('floating')} at={win.get('at')} size={win.get('size')} "
            f"monitor={win.get('monitor')} workspace={win.get('workspace')}")

        # Only floating windows (infinite desktop); tiled ones are always visible.
        if not win.get("floating"):
            log("SALIO: floating es False/None -> se ignora (no deberia pasar para ventanas del infinite desktop)")
            return

        monitors = hyprctl_json(["monitors"]) or []
        if not monitors:
            log("SALIO: 'hyprctl monitors -j' no devolvio nada")
            return
        log(f"monitors: {[(m.get('name'), m.get('x'), m.get('y'), m.get('width'), m.get('height'), m.get('focused')) for m in monitors]}")

        visible = is_window_visible(win, monitors)
        log(f"is_window_visible = {visible}")
        if visible:
            log("SALIO: la ventana ya se solapa con un monitor -> no se peekea (esto es correcto SOLO si de verdad ya es visible)")
            return

        mon = get_focused_monitor(monitors)
        if not mon:
            log("SALIO: no hay monitor enfocado")
            return
        log(f"monitor destino: {mon.get('name')} x={mon['x']} y={mon['y']} w={mon['width']} h={mon['height']}")

        state = load_state()
        if address not in state:
            state[address] = {"x": win["at"][0], "y": win["at"][1]}
            save_state(state)
            log(f"posicion original guardada: {state[address]}")
        else:
            log(f"ya habia posicion original guardada: {state[address]}")

        tx, ty = compute_peek_target(win, mon)
        log(f"moviendo a target=({tx},{ty})")
        result = move_window_exact(tx, ty, address)
        log(f"dispatch resultado: returncode={result.returncode} stdout={result.stdout!r} stderr={result.stderr!r}")


def peek_instant(addresses):
    """peek() for several windows at once without animation. windowsMove is only
    turned off when a window actually moves, so a quick re-hover doesn't cut a pan
    animation short.
    """
    log(f"--- peek_instant({addresses}) ---")
    with noanim_lock(), desktop_lock():
        clients = {w.get("address", "").lower(): w for w in (hyprctl_json(["clients"]) or [])}
        monitors = hyprctl_json(["monitors"]) or []
        mon = get_focused_monitor(monitors)
        if not mon:
            return
        state = load_state()
        moves = []
        for address in addresses:
            win = clients.get(address.lower())
            if not win or not win.get("floating") or is_window_visible(win, monitors):
                continue
            if address not in state:
                state[address] = {"x": win["at"][0], "y": win["at"][1]}
            tx, ty = compute_peek_target(win, mon)
            moves.append((tx, ty, address))
        if not moves:
            log("peek_instant: nada que mover")
            return
        save_state(state)
        log(f"peek_instant: moviendo {moves}")
        move_windows_instant(moves)


def setpos(address, x, y):
    """Writes the original position for this address directly, without asking
    hyprctl. Used by the Quickshell window map: right after a drag, "clients -j"
    can still report the old position. Overwrites any saved state on purpose; the
    peek() chained after it keeps this value and only decides whether to move the
    window to a corner.
    """
    with desktop_lock():
        state = load_state()
        state[address] = {"x": int(x), "y": int(y)}
        save_state(state)
        log(f"setpos({address}): posicion original fijada manualmente a x={x} y={y}")


def restore(address):
    with desktop_lock():
        state = load_state()
        orig = state.get(address)
        if not orig:
            return

        move_window_exact(orig["x"], orig["y"], address)

        del state[address]
        save_state(state)


def cancel(address):
    """Drops the saved original position without moving the window. Used when a
    taskbar click already centered a peeked window, so restore() mustn't undo it.
    """
    with desktop_lock():
        state = load_state()
        if address in state:
            del state[address]
            save_state(state)
            log(f"cancel({address}): registro borrado sin mover la ventana")


def declutter(address):
    """peek() that always moves the window, even if it's visible: clears the desktop
    while a widget is dragged. Shares the peek state, so restore() works the same.
    """
    log(f"--- declutter({address}) ---")
    with desktop_lock():
        win = find_client(address)
        if not win:
            log("declutter: NO encontro la ventana (address no matcheo ninguna en 'hyprctl clients -j')")
            return

        if not win.get("floating"):
            log("declutter SALIO: floating es False/None -> se ignora")
            return

        monitors = hyprctl_json(["monitors"]) or []
        if not monitors:
            log("declutter SALIO: 'hyprctl monitors -j' no devolvio nada")
            return

        mon = get_focused_monitor(monitors)
        if not mon:
            log("declutter SALIO: no hay monitor enfocado")
            return

        state = load_state()
        if address not in state:
            state[address] = {"x": win["at"][0], "y": win["at"][1]}
            save_state(state)
            log(f"declutter: posicion original guardada: {state[address]}")
        else:
            log(f"declutter: ya habia posicion original guardada: {state[address]}")

        tx, ty = compute_peek_target(win, mon)
        log(f"declutter: moviendo a target=({tx},{ty})")
        result = move_window_exact(tx, ty, address)
        log(f"declutter: dispatch resultado: returncode={result.returncode} stdout={result.stdout!r} stderr={result.stderr!r}")


def main():
    if len(sys.argv) >= 3 and sys.argv[1] == "peek-instant":
        try:
            peek_instant(sys.argv[2:])
        except Exception:
            log("EXCEPCION:\n" + traceback.format_exc())
        return
    if len(sys.argv) < 3 or sys.argv[1] not in ("peek", "restore", "cancel", "setpos", "declutter"):
        print("Uso: peek_window.py <peek|restore|cancel|declutter> <address>")
        print("     peek_window.py setpos <address> <x> <y>")
        sys.exit(1)

    action, address = sys.argv[1], sys.argv[2]
    try:
        if action == "peek":
            peek(address)
        elif action == "restore":
            restore(address)
        elif action == "declutter":
            declutter(address)
        elif action == "setpos":
            if len(sys.argv) < 5:
                print("Uso: peek_window.py setpos <address> <x> <y>")
                sys.exit(1)
            setpos(address, sys.argv[3], sys.argv[4])
        else:
            cancel(address)
    except Exception:
        log("EXCEPCION:\n" + traceback.format_exc())


if __name__ == "__main__":
    main()