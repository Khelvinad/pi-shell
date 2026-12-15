#!/usr/bin/env python3
"""Save and restore layouts of already running Hyprland windows.

Explicit reopen mode launches only uniquely matched installed desktop entries.
No automatic restoration, shell expansion or document recovery. Fullscreen,
special and pinned windows are excluded.
"""
import argparse
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile
import time
from collections import Counter
from alloy_query import query_json
from alloy_apps import reopen, desktop_catalog, roots, launch_plan
from hypr_ipc import move_window_exact_lua, resize_window_exact_lua, desktop_lock

ADDRESS = re.compile(r"0x[0-9a-fA-F]+\Z")
MAX = 128
NAME = re.compile(r"[A-Za-z0-9][A-Za-z0-9_-]{0,47}\Z")

def record(client):
    if not isinstance(client, dict) or not client.get("mapped", True) or client.get("hidden") or client.get("pinned") or client.get("fullscreen") or client.get("fullscreenClient"):
        return None
    ws = client.get("workspace") or {}
    workspace = ws.get("id")
    if type(workspace) is not int or not 1 <= workspace <= 2147483647:
        return None
    app = client.get("initialClass") or client.get("class")
    title = client.get("initialTitle") or client.get("title") or ""
    pos = client.get("at")
    size = client.get("size")
    if not isinstance(app, str) or not app or not isinstance(title, str):
        return None
    if not all(isinstance(v, list) and len(v) == 2 and all(type(n) is int and abs(n) <= 1000000 for n in v) for v in (pos, size)):
        return None
    if min(size) < 1:
        return None
    return {"app": app[:512], "title": title[:512], "workspace": workspace,
            "floating": client.get("floating") is True, "at": pos, "size": size}

def make_snapshot(clients):
    return [r for c in clients if (r := record(c)) is not None][:MAX]

def valid_saved(r):
    if not isinstance(r, dict):
        return False
    # Reuse the same bounded validation for data read from disk.
    parsed = record({"initialClass": r.get("app"), "initialTitle": r.get("title"),
                     "workspace": {"id": r.get("workspace")}, "at": r.get("at"),
                     "size": r.get("size"), "floating": r.get("floating")})
    return parsed is not None and parsed == r

def plan(saved, clients, move_workspaces=False, reopened=None):
    # Ambiguous class/title matches are skipped, not guessed.
    current = []
    for c in clients:
        r = record(c)
        a = c.get("address", "") if isinstance(c, dict) else ""
        if r and isinstance(a, str) and ADDRESS.fullmatch(a):
            current.append((r, a))
    keys = Counter((r["app"], r["title"]) for r in saved if valid_saved(r))
    app_counts = Counter(r["app"].casefold() for r in saved if valid_saved(r))
    reopened = reopened or {}
    result = []
    used = set()
    for r in saved[:MAX]:
        if not valid_saved(r):
            continue
        key = (r["app"], r["title"])
        matches = [(now, a) for now, a in current if (now["app"], now["title"]) == key]
        if keys[key] != 1:
            continue
        if not matches and app_counts[r["app"].casefold()] == 1:
            # A newly launched app may have a different initial title. Only
            # allow a unique new address belonging to that requested app.
            allowed = reopened.get(r["app"].casefold(), set())
            matches = [(now, a) for now, a in current if a in allowed]
        if len(matches) != 1:
            continue
        now, address = matches[0]
        if address in used or now["floating"] != r["floating"]:
            continue
        if now["workspace"] != r["workspace"]:
            if not move_workspaces:
                continue
            result.append(f'hl.dsp.window.move({{ window = "address:{address}", workspace = {r["workspace"]}, follow = false }})')
        used.add(address)
        if r["floating"]:
            result.append(resize_window_exact_lua(*r["size"], address))
            result.append(move_window_exact_lua(*r["at"], address))
    return result

def new_window_matches(saved, before, after, requested):
    old = {c.get("address") for c in before if isinstance(c, dict)}
    result = {}
    counts = Counter(r["app"].casefold() for r in saved if valid_saved(r))
    for app, aliases in requested.items():
        if counts[app] != 1:
            continue
        matches = []
        for c in after:
            r = record(c)
            if not r or c.get("address") in old:
                continue
            address = c.get("address", "")
            if isinstance(address, str) and ADDRESS.fullmatch(address) and r["app"].casefold() in aliases:
                matches.append(address)
        if len(matches) == 1:
            result[app] = set(matches)
    return result

def restore_session(saved, before, timeout=12):
    catalog = desktop_catalog(roots())
    planned = launch_plan(saved, before, catalog)
    requested = {}
    for path, aliases in catalog:
        if path in planned:
            for r in saved:
                app = r["app"].casefold()
                if app in aliases:
                    requested[app] = aliases
    successful = set()
    launched, failed = reopen(saved, before, catalog=catalog, successful=successful)
    requested = {app:aliases for app, aliases in requested.items()
                 if any(path in successful and app in keys for path, keys in catalog)}
    if launched:
        deadline = time.monotonic() + timeout
        # Wait only during this explicitly requested restore. Do not keep a
        # desktop lock while application startup or user interaction proceeds.
        while time.monotonic() < deadline:
            try:
                current = query_json("clients")
                matches = new_window_matches(saved, before, current, requested)
                if len(matches) == len(requested):
                    break
            except (OSError, ValueError, subprocess.SubprocessError):
                pass
            time.sleep(.35)
    return requested, launched, failed

def location(name=""):
    if name and not NAME.fullmatch(name):
        raise ValueError("invalid layout name")
    root = Path(os.environ.get("XDG_STATE_HOME") or Path.home() / ".local/state") / "pi-shell"
    root.mkdir(mode=0o700, parents=True, exist_ok=True)
    if not name:
        return root / "layout.json"
    layouts = root / "layouts"
    layouts.mkdir(mode=0o700, exist_ok=True)
    return layouts / (name + ".json")

def save_file(path, entries):
    fd, tmp = tempfile.mkstemp(prefix=".layout-", dir=path.parent)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            json.dump({"version": 1, "windows": entries}, f)
            f.flush()
            os.fsync(f.fileno())
        os.replace(tmp, path)
    finally:
        if os.path.exists(tmp):
            os.unlink(tmp)

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("save", "restore", "clear", "reopen", "session"))
    parser.add_argument("--move-workspaces", action="store_true",
                        help="also move matched windows across numbered workspaces")
    parser.add_argument("--name", default="", help="named layout; blank uses the original default snapshot")
    args = parser.parse_args()
    try:
        path = location(args.name)
        if args.action == "clear":
            path.unlink(missing_ok=True)
            print("Saved layout cleared.")
            return 0
        if args.action == "save":
            entries = make_snapshot(query_json("clients"))
            save_file(path, entries)
            print(f"Saved {len(entries)} window records.")
            return 0
        if path.stat().st_size > 1024 * 1024:
            raise ValueError("layout exceeds size limit")
        data = json.loads(path.read_text())
        if data.get("version") != 1 or not isinstance(data.get("windows"), list) or len(data["windows"]) > MAX:
            raise ValueError("invalid layout")
        if args.action == "reopen":
            entries = [r for r in data["windows"] if valid_saved(r)]
            launched, failed = reopen(entries, query_json("clients"))
            print(f"Requested {launched} app launches; {failed} failed. Restore layout separately once windows are ready.")
            return 1 if failed else 0
        saved = [r for r in data["windows"] if valid_saved(r)]
        requested, launched, failed = {}, 0, 0
        before = []
        if args.action == "session":
            before = query_json("clients")
            requested, launched, failed = restore_session(saved, before)
            print(f"Requested {launched} launches; {failed} failed.", flush=True)
        # Serialize only the final read and placement, not app startup.
        with desktop_lock():
            current = query_json("clients")
            reopened = new_window_matches(saved, before, current, requested)
            operations = plan(saved, current, args.move_workspaces, reopened)
            if not operations:
                print(f"No unambiguous matching geometry changes; {launched} launches requested, {failed} failed.")
                return 1 if failed else 0
            completed = 0
            for expr in operations:
                result = subprocess.run(["hyprctl", "dispatch", expr], capture_output=True, text=True, timeout=2)
                if result.returncode or not result.stdout.strip().lower().startswith("ok"):
                    print(f"Restore stopped after {completed} of {len(operations)} operations.")
                    return 1
                completed += 1
            print(f"Applied {completed} layout operations; {launched} launches requested, {failed} failed.")
        return 1 if failed else 0
    except (OSError, ValueError, TypeError, AttributeError, subprocess.SubprocessError) as exc:
        print(f"Layout operation failed: {type(exc).__name__}")
        return 1

if __name__ == "__main__":
    raise SystemExit(main())
