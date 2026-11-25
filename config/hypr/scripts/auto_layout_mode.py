#!/usr/bin/env python3
"""
auto_layout_mode.py

Decides floating vs tiled for every NEW window, following the majority
mode of the windows already open on the same workspace.

A window_rule can't do this: rules match static properties (class, title),
not live state like how many windows are open and in which mode. The
"todas-flotantes" rule stays as the fallback (a new window starts floating);
this script only toggles it to tiled afterwards when most of the workspace
is tiled. Ties and the first window of a workspace are left alone.

It listens on Hyprland's event socket (socket2) for
"openwindow>>ADDRESS,WORKSPACE,CLASS,TITLE". The event address has no "0x"
prefix (hyprctl clients -j does), so it is normalized first.

Started at login from hyprland.lua; independent of infinite_desktop_core.py,
it only shares hypr_ipc.py for dispatching.

"""
import sys, os, socket, subprocess, json, time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hypr_ipc import toggle_floating, desktop_lock

# Window classes that are never counted or toggled (e.g. Quickshell overlays)
IGNORE_CLASSES = set()

RETRY_DELAYS = (0.0, 0.05, 0.15)  # retries in case the event arrives before "clients -j" lists the window


def get_socket2_path():
    sig = os.environ.get('HYPRLAND_INSTANCE_SIGNATURE')
    runtime = os.environ.get('XDG_RUNTIME_DIR') or f'/run/user/{os.getuid()}'
    if not sig:
        raise RuntimeError("HYPRLAND_INSTANCE_SIGNATURE no esta seteada")
    return f'{runtime}/hypr/{sig}/.socket2.sock'


def get_clients():
    try:
        r = subprocess.run(['hyprctl', 'clients', '-j'],
                            capture_output=True, text=True, timeout=1)
        return json.loads(r.stdout)
    except Exception:
        return []


def normalize_address(addr):
    addr = addr.strip()
    return addr if addr.startswith('0x') else f'0x{addr}'


def decide_and_apply(new_address):
    # Wait for the window outside the lock (up to ~0.2 s), then take the lock
    # to read the state and toggle atomically with respect to Super+D.
    new_win = None
    for delay in RETRY_DELAYS:
        if delay:
            time.sleep(delay)
        clients = get_clients()
        new_win = next((w for w in clients if w.get('address') == new_address), None)
        if new_win is not None:
            break
    if new_win is None:
        return  # window already closed, or a malformed event

    if new_win.get('class', '') in IGNORE_CLASSES:
        return

    with desktop_lock():
        # Re-read clients inside the lock: floating_tile_toggle.py may have run a batch while we waited.
        clients = get_clients()
        new_win = next((w for w in clients if w.get('address') == new_address), None)
        if new_win is None:
            return

        ws_id = new_win.get('workspace', {}).get('id')
        if ws_id is None:
            return

        others = [w for w in clients
                  if w.get('address') != new_address
                  and w.get('workspace', {}).get('id') == ws_id
                  and w.get('class', '') not in IGNORE_CLASSES]

        if not others:
            return  # first window of the workspace: keep the rule's floating

        floating_count = sum(1 for w in others if w.get('floating'))
        tiled_count = len(others) - floating_count

        if floating_count == tiled_count:
            return  # tie: keep the default (floating)

        should_be_floating = floating_count > tiled_count
        is_floating = bool(new_win.get('floating', False))

        if should_be_floating != is_floating:
            toggle_floating(new_address)


def listen_loop():
    path = get_socket2_path()
    buf = ''
    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as s:
        s.connect(path)
        print(f"[auto_layout_mode] conectado a {path}", flush=True)
        while True:
            data = s.recv(4096)
            if not data:
                raise ConnectionError("socket2 cerro la conexion")
            buf += data.decode('utf-8', errors='ignore')
            while '\n' in buf:
                line, buf = buf.split('\n', 1)
                if not line.startswith('openwindow>>'):
                    continue
                payload = line[len('openwindow>>'):]
                addr_raw = payload.split(',', 1)[0]
                if not addr_raw:
                    continue
                try:
                    decide_and_apply(normalize_address(addr_raw))
                except Exception as e:
                    print(f"[auto_layout_mode] error procesando {line!r}: {e}", flush=True)


def main():
    # Reconnect if socket2 drops (e.g. Hyprland reloaded).
    while True:
        try:
            listen_loop()
        except Exception as e:
            print(f"[auto_layout_mode] desconectado ({e}), reintentando en 2s...", flush=True)
            time.sleep(2)


if __name__ == '__main__':
    main()
