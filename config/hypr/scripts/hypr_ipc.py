#!/usr/bin/env python3
"""
hypr_ipc.py
hyprctl helpers for Hyprland >= 0.55 (Lua config).

Since 0.55 `hyprctl dispatch` takes a Lua expression run against hl.dsp.*
instead of the old positional syntax (by design, see
github.com/hyprwm/Hyprland/discussions/14255):

    hyprctl dispatch 'hl.dsp.window.float({ action = "toggle" })'

Every dispatch goes through this module so an API change only touches one file.
All helpers were tested live. Exact move/resize use plain "x" / "y" fields
(not "coords" or "size"), with an optional "relative" that defaults to false.

"""
import subprocess
import json
import fcntl
from contextlib import contextmanager
import os
from alloy_query import COMMANDS, direct_json
RUNTIME_DIR = os.environ.get("XDG_RUNTIME_DIR") or "/tmp"  # per-user; /tmp is shared between users


def _run(args, timeout=2):
    return subprocess.run(["hyprctl"] + args, capture_output=True, text=True, timeout=timeout)


def hyprctl_json(args, timeout=2):
    """Read-only queries (clients, activewindow, monitors...); not affected by the dispatch change."""
    if len(args) == 1 and args[0] in COMMANDS:
        try:
            return direct_json(args[0])
        except (OSError, ValueError):
            pass
    # Retain the original timeout and empty-response behavior.
    r = _run(args + ["-j"], timeout=timeout)
    return json.loads(r.stdout) if r.stdout.strip() else None


# Scripts that read window positions from "clients -j" and then move windows
# (peek_window.py, focus_window_from_taskbar.py, navigate_windows.py) must hold
# this exclusive file lock for the whole read-then-move cycle. Otherwise one can
# read another's half-applied move and the windows creep closer instead of centering.

DESKTOP_LOCK_FILE = os.path.join(RUNTIME_DIR, "qs_infinite_desktop.lock")


@contextmanager
def desktop_lock():
    fd = open(DESKTOP_LOCK_FILE, "w")
    try:
        fcntl.flock(fd, fcntl.LOCK_EX)
        yield
    finally:
        fcntl.flock(fd, fcntl.LOCK_UN)
        fd.close()


# Instant windowsMove off/on for the taskbar peek. The "on" values must match
# hl.animation windowsMove in hyprland.lua. Hold noanim_lock() for the whole
# off -> move -> on cycle; scripts that animate windows take it too.
NOANIM_LOCK_FILE = os.path.join(RUNTIME_DIR, "qs_peek_noanim.lock")
WINDOWS_MOVE_OFF = 'hl.animation({ leaf = "windowsMove", enabled = false })'
WINDOWS_MOVE_ON = 'hl.animation({ leaf = "windowsMove", enabled = true, speed = 6, spring = "elasticSmoth" })'


@contextmanager
def noanim_lock():
    fd = open(NOANIM_LOCK_FILE, "w")
    try:
        fcntl.flock(fd, fcntl.LOCK_EX)
        yield
    finally:
        fcntl.flock(fd, fcntl.LOCK_UN)
        fd.close()


def move_windows_instant(moves, timeout=2):
    """moves: list of (x, y, address), moved in one batch with windowsMove off.
    Call with noanim_lock() and desktop_lock() held.
    """
    if not moves:
        return
    _run(["eval", WINDOWS_MOVE_OFF], timeout=timeout)
    try:
        batch([move_window_exact_lua(x, y, a) for x, y, a in moves])
    finally:
        _run(["eval", WINDOWS_MOVE_ON], timeout=timeout)


def dispatch(lua_expr, timeout=2):
    """Runs hyprctl dispatch '<lua_expr>' (a full hl.dsp.*(...) call)."""
    return _run(["dispatch", lua_expr], timeout=timeout)


def dispatch_async(lua_expr):
    subprocess.Popen(["hyprctl", "dispatch", lua_expr],
                      stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def batch(lua_exprs, timeout=5):
    """lua_exprs: list of full hl.dsp.*(...) calls"""
    cmd = " ; ".join(f"dispatch {e}" for e in lua_exprs)
    return subprocess.run(["hyprctl", "--batch", cmd], capture_output=True, timeout=timeout)


def batch_async(lua_exprs):
    if not lua_exprs:
        return
    cmd = " ; ".join(f"dispatch {e}" for e in lua_exprs)
    subprocess.Popen(["hyprctl", "--batch", cmd],
                      stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


# Dispatch helpers

def toggle_floating_lua(address=None):
    w = f', window = "address:{address}"' if address else ""
    return f'hl.dsp.window.float({{ action = "toggle"{w} }})'

def toggle_floating(address=None):
    return dispatch(toggle_floating_lua(address))


def focus_window_lua(address):
    return f'hl.dsp.focus({{ window = "address:{address}" }})'

def focus_window(address):
    return dispatch(focus_window_lua(address))


def move_focus_lua(direction_lud):  # 'l' | 'r' | 'u' | 'd'
    return f'hl.dsp.focus({{ direction = "{direction_lud}" }})'

def move_focus(direction_lud):
    return dispatch(move_focus_lua(direction_lud))


def move_window_tiled_lua(direction_lud):
    return f'hl.dsp.window.move({{ direction = "{direction_lud}" }})'

def move_window_tiled(direction_lud):
    return dispatch(move_window_tiled_lua(direction_lud))


def exec_cmd_lua(cmd):
    escaped = cmd.replace('\\', '\\\\').replace('"', '\\"')
    return f'hl.dsp.exec_cmd("{escaped}")'


# Exact pixel move/resize (old movewindowpixel / resizewindowpixel exact)

def move_window_exact_lua(x, y, address):
    return (f'hl.dsp.window.move({{ window = "address:{address}", '
            f'x = {int(x)}, y = {int(y)}, relative = false }})')

def move_window_exact(x, y, address, timeout=2):
    return dispatch(move_window_exact_lua(x, y, address), timeout=timeout)

def move_window_exact_async(x, y, address):
    dispatch_async(move_window_exact_lua(x, y, address))


def resize_window_exact_lua(w, h, address):
    return (f'hl.dsp.window.resize({{ window = "address:{address}", '
            f'x = {int(w)}, y = {int(h)}, relative = false }})')

def resize_window_exact(w, h, address, timeout=2):
    return dispatch(resize_window_exact_lua(w, h, address), timeout=timeout)


# Do not use move_window_instant: toggling windowsMove per call also broke other
# animations (config changes apply at the end of each event, so the three hyprctl
# calls don't settle cleanly). Kept for reference only; peek/restore use
# move_window_exact. To reset the animation:
#   hyprctl eval 'hl.animation({ leaf = "windowsMove", enabled = true, speed = 8, bezier = "default" })'

def get_animation_leaf(leaf, timeout=2):
    r = _run(["animations", "-j"], timeout=timeout)
    try:
        data = json.loads(r.stdout)
    except Exception:
        return None
    anims = data[0] if (isinstance(data, list) and len(data) == 2
                        and isinstance(data[0], list)) else data
    if not isinstance(anims, list):
        return None
    for a in anims:
        if isinstance(a, dict) and a.get("name") == leaf:
            return a
    return None


def get_effective_animation(leaf, timeout=2):
    info = get_animation_leaf(leaf, timeout=timeout)
    if info and info.get("overridden") and info.get("speed"):
        return info
    return get_animation_leaf("global", timeout=timeout)


def set_windows_move_animation(enabled, timeout=2):
    if not enabled:
        return _run(["eval", 'hl.animation({ leaf = "windowsMove", enabled = false })'],
                    timeout=timeout)

    info = get_effective_animation("windowsMove", timeout=timeout)
    speed = (info.get("speed") if info else None) or 8
    bezier = info.get("bezier") if info else None
    style = info.get("style") if info else None

    fields = [f'leaf = "windowsMove"', "enabled = true", f"speed = {speed}"]
    if bezier:
        fields.append(f'bezier = "{bezier}"')
    if style:
        fields.append(f'style = "{style}"')

    expr = "hl.animation({ " + ", ".join(fields) + " })"
    return _run(["eval", expr], timeout=timeout)


def move_window_instant(x, y, address, timeout=2):
    """move_window_exact with windowsMove off around the jump. Only call with
    desktop_lock() held (see the note above).
    """
    set_windows_move_animation(False, timeout=timeout)
    result = move_window_exact(x, y, address, timeout=timeout)
    set_windows_move_animation(True, timeout=timeout)
    return result




# Taskbar peek state (see peek_window.py). focus_window_from_taskbar.py reads it too,
# so a peeked window is panned from its real position, not its corner.

PEEK_STATE_FILE = os.path.join(RUNTIME_DIR, "qs_peek_state.json")


def _load_peek_state():
    try:
        with open(PEEK_STATE_FILE) as f:
            return json.load(f)
    except Exception:
        return {}


def _save_peek_state(state):
    try:
        with open(PEEK_STATE_FILE, "w") as f:
            json.dump(state, f)
    except Exception:
        pass


def pop_peek_original_pos(address):
    """Pops the original position saved by a pending peek of 'address' as
    {"x":.., "y":..}, or None.
    """
    state = _load_peek_state()
    orig = state.pop(address, None)
    if orig is not None:
        _save_peek_state(state)
    return orig