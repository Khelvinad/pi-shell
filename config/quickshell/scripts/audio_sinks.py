#!/usr/bin/env python3
"""Audio outputs for the shell: `list` prints JSON {default, outputs}, one entry per available port
(virtual sinks such as the EQ filter are skipped); `set SINK [PORT]` makes it the default and moves
the playing streams there."""
import json
import os
import subprocess
import sys


def pactl(*args):
    return subprocess.run(["pactl", *args], capture_output=True, text=True, env={**os.environ, "LC_ALL": "C"}).stdout


def kind(props, port):
    bus = props.get("device.bus", "")
    text = " ".join([port.get("type", ""), port.get("name", ""), props.get("device.form_factor", "")]).lower()
    if bus == "bluetooth":
        return "bluetooth"
    if "hdmi" in text or "displayport" in text:
        return "hdmi"
    if "headphone" in text or "headset" in text:
        return "headphones"
    if bus == "usb":
        return "usb"
    return "speaker"


def outputs():
    sinks = json.loads(pactl("-f", "json", "list", "sinks") or "[]")
    out = []
    for s in sinks:
        props = s.get("properties", {})
        if props.get("node.virtual") in (True, "true") or s["name"].startswith("qs_") or props.get("media.class") != "Audio/Sink":
            continue
        ports = [p for p in s.get("ports", []) if p.get("availability") != "not available"] or [{}]
        for p in ports:
            title = p.get("description") or s.get("description", s["name"])
            card = s.get("description", "") if p else ""
            # HDMI sinks carry the monitor name in brackets: show it as the title
            if "[" in card and kind(props, p) == "hdmi":
                title, card = card[card.rindex("[") + 1:].rstrip("]"), title
            out.append({
                "sink": s["name"],
                "port": p.get("name", ""),
                "title": title,
                "card": card,
                "kind": kind(props, p),
                "activePort": not p or s.get("active_port") == p.get("name"),
                "multi": len(ports) > 1,
            })
    return out


def set_output(sink, port):
    if port:
        pactl("set-sink-port", sink, port)
    pactl("set-default-sink", sink)
    for st in json.loads(pactl("-f", "json", "list", "sink-inputs") or "[]"):
        name = st.get("properties", {}).get("node.name", "")
        if not name.startswith("qs_eq"):
            pactl("move-sink-input", str(st["index"]), sink)


def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else "list"
    if cmd == "set" and len(sys.argv) > 2:
        set_output(sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else "")
        return
    print(json.dumps({"default": pactl("get-default-sink").strip(), "outputs": outputs()}))


if __name__ == "__main__":
    main()
