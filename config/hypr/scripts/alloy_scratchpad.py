#!/usr/bin/env python3
"""Named Hyprland special-workspace tools, explicitly invoked by the user.

The default unnamed scratchpad and existing keybindings remain untouched.
No window launch, persistence, or command interpolation from titles.
"""
import argparse
import json
import re
import subprocess
from alloy_query import query_json
from hypr_ipc import desktop_lock, dispatch

NAME = re.compile(r"[A-Za-z0-9][A-Za-z0-9_-]{0,31}\Z")
ADDRESS = re.compile(r"0x[0-9a-fA-F]+\Z")
PREFIX = "pi-alloy-"

def pad_name(name):
    if not NAME.fullmatch(name):
        raise ValueError("invalid scratchpad name")
    return PREFIX + name

def valid_client(c):
    return (isinstance(c, dict) and isinstance(c.get("address"), str)
            and ADDRESS.fullmatch(c["address"]) and c.get("mapped", True)
            and not c.get("pinned") and not c.get("fullscreen")
            and not c.get("fullscreenClient"))

def candidates(clients):
    result = []
    for c in clients:
        if not valid_client(c):
            continue
        ws = c.get("workspace") or {}
        ident = ws.get("id")
        name = ws.get("name", "")
        if type(ident) is not int or not (ident > 0 or
                isinstance(name, str) and name.startswith("special:" + PREFIX)):
            continue
        title = str(c.get("title") or c.get("class") or "Window")[:150]
        result.append({"address": c["address"], "title": title,
                       "workspace": name if isinstance(name, str) else str(ident)})
        if len(result) >= 128:
            break
    return result

def expression(action, name, address, clients, workspace=None):
    pad = pad_name(name)
    target = "special:" + pad
    if action == "toggle":
        if not any(valid_client(c) and (c.get("workspace") or {}).get("name") == target for c in clients):
            raise ValueError("scratchpad is empty")
        return f'hl.dsp.workspace.toggle_special("{pad}")'
    if not ADDRESS.fullmatch(address):
        raise ValueError("invalid window address")
    client = next((c for c in clients if valid_client(c) and c["address"] == address), None)
    if client is None:
        raise ValueError("window is unavailable")
    ws = client.get("workspace") or {}
    if action == "store":
        if type(ws.get("id")) is not int or ws["id"] <= 0:
            raise ValueError("select a window on a normal workspace")
        dest = '"' + target + '"'
    elif action == "release":
        if ws.get("name") != target:
            raise ValueError("window is not in this scratchpad")
        if type(workspace) is not int or not 1 <= workspace <= 2147483647:
            raise ValueError("no normal active workspace")
        dest = str(workspace)
    else:
        raise ValueError("unsupported operation")
    return f'hl.dsp.window.move({{ window = "address:{address}", workspace = {dest}, follow = false }})'

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("action", choices=("list", "store", "toggle", "release"))
    p.add_argument("--name", default="")
    p.add_argument("--address", default="")
    a = p.parse_args()
    try:
        with desktop_lock():
            clients = query_json("clients")
            if a.action == "list":
                print(json.dumps(candidates(clients), ensure_ascii=False))
                return 0
            workspace = query_json("activeworkspace").get("id") if a.action == "release" else None
            expr = expression(a.action, a.name, a.address, clients, workspace)
            result = dispatch(expr)
            if result.returncode or not result.stdout.strip().lower().startswith("ok"):
                raise RuntimeError("Hyprland rejected the operation")
        print("Scratchpad operation applied.")
        return 0
    except (OSError, ValueError, AttributeError, TypeError, RuntimeError, subprocess.SubprocessError) as exc:
        print("Scratchpad operation failed: " + str(exc)[:200])
        return 1

if __name__ == "__main__":
    raise SystemExit(main())
