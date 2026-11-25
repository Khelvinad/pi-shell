#!/usr/bin/env python3
"""One-shot JSON snapshot of what may keep the session awake (fullscreen, media, inhibitors)."""
import json
import os
import subprocess


def run(cmd):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=3).stdout
    except (OSError, subprocess.SubprocessError):
        return ""


def load(cmd, empty):
    try:
        return json.loads(run(cmd) or "null") or empty
    except ValueError:
        return empty


def fullscreen_windows():
    visible = set()
    for m in load(["hyprctl", "-j", "monitors"], []):
        visible.add((m.get("activeWorkspace") or {}).get("id"))
        sp = (m.get("specialWorkspace") or {}).get("id")
        if sp:
            visible.add(sp)
    out = []
    for c in load(["hyprctl", "-j", "clients"], []):
        fs = int(c.get("fullscreen") or 0)
        if fs & 2 and (c.get("workspace") or {}).get("id") in visible and not c.get("hidden"):
            out.append({"cls": c.get("class", ""), "pid": c.get("pid", 0), "title": c.get("title", "")})
    return out


def audio_streams():
    out = []
    for s in load(["pactl", "-f", "json", "list", "sink-inputs"], []):
        p = s.get("properties") or {}
        binary = p.get("application.process.binary", "")
        if binary in ("quickshell", "qs") or p.get("media.role") in ("event", "notification"):
            continue
        if p.get("node.virtual") == "true" or p.get("node.passive") == "true":
            continue
        if s.get("corked") or s.get("mute"):
            continue
        out.append({"name": p.get("application.name", ""), "bin": binary,
                    "pid": int(p.get("application.process.id") or 0)})
    return out


def players():
    out = []
    for line in run(["playerctl", "-a", "status", "-f", "{{playerName}}\t{{status}}"]).splitlines():
        name, _, status = line.partition("\t")
        if status == "Playing" and name != "playerctld":
            out.append(name)
    return out


def idle_inhibited():
    data = load(["busctl", "--json=short", "call", "org.freedesktop.login1", "/org/freedesktop/login1",
                 "org.freedesktop.login1.Manager", "ListInhibitors"], {})
    rows = (data.get("data") or [[]])[0] if isinstance(data, dict) else []
    return [r[1] for r in rows if "idle" in r[0].split(":") and r[3] == "block"]


print(json.dumps({
    "fullscreen": fullscreen_windows(),
    "streams": audio_streams(),
    "players": players(),
    "inhibitors": idle_inhibited(),
    "pacman": os.path.exists("/var/lib/pacman/db.lck"),
}))
