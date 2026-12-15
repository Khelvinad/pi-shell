#!/usr/bin/env python3
"""Explicit window-zone placement on the selected floating window's monitor."""
import argparse
import json
import math
import subprocess
from alloy_query import query_json
from alloy_scratchpad import valid_client, ADDRESS
from hypr_ipc import desktop_lock, dispatch, resize_window_exact_lua, move_window_exact_lua

ZONES = {
    "left": (0, 0, .5, 1), "right": (.5, 0, .5, 1),
    "topLeft": (0, 0, .5, .5), "topRight": (.5, 0, .5, .5),
    "bottomLeft": (0, .5, .5, .5), "bottomRight": (.5, .5, .5, .5),
    "wide": (0, 0, 2/3, 1), "narrow": (2/3, 0, 1/3, 1),
    "full": (0, 0, 1, 1),
}

def eligible(c):
    return (valid_client(c) and c.get("floating") is True and not c.get("hidden")
            and type((c.get("workspace") or {}).get("id")) is int
            and c["workspace"]["id"] > 0)

def workarea(m):
    if m.get("disabled"):
        raise ValueError("monitor unavailable")
    scale = float(m["scale"])
    if not math.isfinite(scale) or not .1 <= scale <= 10:
        raise ValueError("invalid monitor scale")
    w, h = int(m["width"]), int(m["height"])
    if int(m.get("transform", 0)) in (1, 3, 5, 7):
        w, h = h, w
    w, h = round(w / scale), round(h / scale)
    reserved = m.get("reserved", [0, 0, 0, 0])
    if not isinstance(reserved, list) or len(reserved) != 4:
        raise ValueError("invalid reserved area")
    left, top, right, bottom = [max(0, int(x)) for x in reserved]
    x, y = int(m["x"]) + left, int(m["y"]) + top
    w, h = w - left - right, h - top - bottom
    if w < 160 or h < 120:
        raise ValueError("usable area too small")
    return x, y, w, h

def geometry(m, zone, gap=8):
    if zone not in ZONES or type(gap) is not int or not 0 <= gap <= 30:
        raise ValueError("invalid zone or gap")
    x, y, w, h = workarea(m)
    fx, fy, fw, fh = ZONES[zone]
    a, b = round(w * fx), round(h * fy)
    c, d = round(w * (fx + fw)), round(h * (fy + fh))
    result = x + a + gap, y + b + gap, c - a - 2*gap, d - b - 2*gap
    if result[2] < 100 or result[3] < 80:
        raise ValueError("zone too small")
    return result

def edge_zone(monitors, cursor, threshold=24):
    """Find a half, quarter or full work-area target at the monitor edge."""
    for m in monitors:
        try:
            if m.get("disabled"): continue
            scale = float(m["scale"])
            if not math.isfinite(scale) or not .1 <= scale <= 10: continue
            w,h=int(m["width"]),int(m["height"])
            if int(m.get("transform",0)) in (1,3,5,7): w,h=h,w
            w,h=round(w/scale),round(h/scale)
            px,py=cursor["x"]-int(m["x"]),cursor["y"]-int(m["y"])
            if not (0 <= px < w and 0 <= py < h): continue
            left,right=px < threshold,px >= w-threshold
            top,bottom=py < threshold,py >= h-threshold
            if left: return m, "topLeft" if top else "bottomLeft" if bottom else "left"
            if right: return m, "topRight" if top else "bottomRight" if bottom else "right"
            if top: return m, "full"
        except (KeyError, ValueError, TypeError, OverflowError):
            continue
    return None

def rows(clients, monitors):
    by_id = {m.get("id"):m for m in monitors if not m.get("disabled")}
    result = []
    for c in clients:
        if not eligible(c) or c.get("monitor") not in by_id:
            continue
        m = by_id[c["monitor"]]
        try:
            area = workarea(m)
        except (ValueError, TypeError, KeyError, OverflowError):
            continue
        result.append({"address":c["address"], "title":str(c.get("title") or c.get("class") or "Window")[:120],
                       "monitor":str(m.get("name", ""))[:80], "area":area})
        if len(result) >= 128:
            break
    return result

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("action", choices=("list", "apply"))
    p.add_argument("--address", default="")
    p.add_argument("--zone", choices=ZONES, default="full")
    p.add_argument("--gap", type=int, default=8)
    args = p.parse_args()
    try:
        with desktop_lock():
            clients, monitors = query_json("clients"), query_json("monitors")
            if args.action == "list":
                print(json.dumps(rows(clients, monitors), ensure_ascii=False))
                return 0
            if not ADDRESS.fullmatch(args.address):
                raise ValueError("invalid window address")
            c = next((c for c in clients if eligible(c) and c["address"] == args.address), None)
            if c is None:
                raise ValueError("window unavailable or no longer floating")
            m = next((m for m in monitors if m.get("id") == c.get("monitor") and not m.get("disabled")), None)
            if m is None:
                raise ValueError("monitor unavailable")
            x, y, w, h = geometry(m, args.zone, args.gap)
            for expr in (resize_window_exact_lua(w, h, args.address), move_window_exact_lua(x, y, args.address)):
                result = dispatch(expr)
                if result.returncode or not result.stdout.strip().lower().startswith("ok"):
                    raise RuntimeError("Hyprland rejected placement; geometry may have changed partially")
        print("Window placed in selected zone.")
        return 0
    except (OSError, ValueError, TypeError, KeyError, AttributeError, OverflowError, RuntimeError, subprocess.SubprocessError) as exc:
        print("Zone operation failed: " + str(exc)[:200])
        return 1

if __name__ == "__main__":
    raise SystemExit(main())
