"""Conservative, explicit restoration of installed desktop applications.

Only unique class-to-desktop-entry matches are eligible. No saved Exec command,
shell interpolation, automatic login startup, or document restoration.
"""
import configparser
import os
from pathlib import Path
import subprocess

def desktop_catalog(roots):
    catalog = []
    seen = set()
    for root in roots:
        for path in sorted(Path(root).glob("*.desktop")):
            if path.name in seen:
                continue
            # XDG user entries override system entries, including Hidden=true.
            seen.add(path.name)
            try:
                if path.stat().st_size > 262144:
                    continue
                cp = configparser.ConfigParser(interpolation=None, strict=False)
                cp.read(path, encoding="utf-8")
                entry = cp["Desktop Entry"]
                if (entry.get("Type") != "Application" or
                    entry.get("Hidden", "").lower() == "true" or
                    entry.get("NoDisplay", "").lower() == "true" or
                    not entry.get("Exec", "").strip()):
                    continue
                keys = {path.stem.casefold()}
                wm = entry.get("StartupWMClass", "").strip()
                if wm:
                    keys.add(wm.casefold())
                catalog.append((path, keys))
            except (OSError, UnicodeError, configparser.Error, KeyError):
                continue
    return catalog

def roots():
    data = os.environ.get("XDG_DATA_HOME") or str(Path.home() / ".local/share")
    system = os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share"
    return [Path(p) / "applications" for p in [data, *system.split(":")] if p and Path(p).is_absolute()]

def launch_plan(saved, clients, catalog):
    active = set()
    for c in clients:
        if isinstance(c, dict):
            for key in ("class", "initialClass"):
                if isinstance(c.get(key), str):
                    active.add(c[key].casefold())
    selected = []
    for app in dict.fromkeys(r["app"].casefold() for r in saved):
        matches = [(p, keys) for p, keys in catalog if app in keys]
        if len(matches) != 1:
            continue
        path, keys = matches[0]
        if not keys.isdisjoint(active) or path in selected:
            continue
        selected.append(path)
        if len(selected) >= 16:
            break
    return selected

def reopen(saved, clients, catalog=None, successful=None):
    paths = launch_plan(saved, clients, desktop_catalog(roots()) if catalog is None else catalog)
    launched = 0
    failed = 0
    for path in paths:
        try:
            result = subprocess.run(["env", "-u", "MALLOC_CONF", "-u", "GALLIUM_THREAD",
                                     "-u", "mesa_glthread", "gio", "launch", str(path)],
                                    capture_output=True, timeout=5)
            if result.returncode == 0:
                launched += 1
                if successful is not None:
                    successful.add(path)
            else:
                failed += 1
        except (OSError, subprocess.SubprocessError):
            failed += 1
    return launched, failed
