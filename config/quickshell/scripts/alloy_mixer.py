#!/usr/bin/env python3
"""On-demand PulseAudio/PipeWire application-stream controls."""
import argparse
import hashlib
import json
import re
import subprocess

def run(*args):
    return subprocess.run(["pactl", *args], capture_output=True, text=True, timeout=4, check=True).stdout

def stream_rows(raw):
    if not isinstance(raw, list):
        return []
    result = []
    for row in raw:
        if not isinstance(row, dict):
            continue
        index, props = row.get("index"), row.get("properties", {})
        if type(index) is not int or not 0 <= index <= 2147483647 or not isinstance(props, dict):
            continue
        channels = row.get("volume", {})
        if not isinstance(channels, dict):
            continue
        levels = []
        for v in channels.values():
            if not isinstance(v, dict):
                continue
            m = re.fullmatch(r"(\d{1,4})%", str(v.get("value_percent", "")))
            if m:
                levels.append(int(m.group(1)))
        if not levels:
            continue
        identity = [index] + [str(props.get(k, "")) for k in (
            "object.serial", "application.process.id", "application.id", "application.name", "media.name")]
        token = hashlib.sha256(json.dumps(identity).encode()).hexdigest()
        result.append({"id":index, "token":token, "name":str(props.get("application.name") or props.get("media.name") or "Audio stream")[:100],
                       "media":str(props.get("media.name") or "")[:100], "volume":round(sum(levels)/len(levels)),
                       "muted":row.get("mute") is True})
        if len(result) >= 128:
            break
    return result

def get_streams():
    return stream_rows(json.loads(run("-f", "json", "list", "sink-inputs")))

def set_stream(rows, index, token, action, value):
    row = next((r for r in rows if r["id"] == index and r["token"] == token), None)
    if row is None:
        raise ValueError("Stream changed. Refresh the list.")
    if action == "volume" and type(value) is int and 0 <= value <= 100:
        return ["set-sink-input-volume", str(index), f"{value}%"]
    if action == "mute" and type(value) is int and value in (0,1):
        return ["set-sink-input-mute", str(index), str(value)]
    raise ValueError("Invalid stream action")

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("action", choices=("list","volume","mute"))
    p.add_argument("--id", type=int, default=-1)
    p.add_argument("--token", default="")
    p.add_argument("--value", type=int, default=-1)
    a = p.parse_args()
    try:
        rows = get_streams()
        if a.action == "list":
            print(json.dumps(rows, ensure_ascii=False))
        else:
            run(*set_stream(rows, a.id, a.token, a.action, a.value))
            print("Stream updated. Refresh to read its current state.")
        return 0
    except (OSError, ValueError, TypeError, subprocess.SubprocessError) as exc:
        print("Audio operation failed: " + str(exc)[:200])
        return 1

if __name__ == "__main__":
    raise SystemExit(main())
