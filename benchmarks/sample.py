#!/usr/bin/env python3
"""Read-only, PID-aware desktop sampling. No dependencies or config writes."""
import argparse
import csv
import os
from pathlib import Path
import sys
import time

HZ = os.sysconf("SC_CLK_TCK")
NAMES = ("quickshell", "Hyprland", "infinite_desktop_core.py", "qs_portal.py", "cava", "awww-daemon")

def snapshot():
    result = {}
    for proc in Path("/proc").iterdir():
        if not proc.name.isdecimal():
            continue
        try:
            comm = (proc / "comm").read_text().strip()
            args = (proc / "cmdline").read_bytes().split(b"\0")
            name = comm if comm in NAMES else next((n for n in NAMES if any(os.path.basename(a.decode(errors="replace")) == n for a in args)), None)
            if not name:
                continue
            fields = (proc / "stat").read_text().rsplit(")", 1)[1].split()
            key = (int(proc.name), int(fields[19]))
            ticks = int(fields[11]) + int(fields[12])
            mem = {}
            try:
                for line in (proc / "smaps_rollup").read_text().splitlines():
                    k, _, val = line.partition(":")
                    if k in ("Rss", "Pss", "SwapPss"):
                        mem[k] = int(val.split()[0])
            except (OSError, ValueError):
                pass
            result[key] = (name, ticks, mem)
        except (OSError, ValueError, IndexError):
            continue
    return result

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--seconds", type=int, default=30)
    p.add_argument("--interval", type=float, default=1)
    a = p.parse_args()
    if a.seconds <= 0 or a.interval <= 0:
        p.error("positive duration and interval required")
    writer = csv.writer(sys.stdout)
    writer.writerow(("elapsed_s", "pid", "start_ticks", "name", "cpu_percent", "rss_kib", "pss_kib", "swap_pss_kib"))
    start = previous_time = time.monotonic()
    previous = snapshot()
    while time.monotonic() - start < a.seconds:
        time.sleep(a.interval)
        now = time.monotonic()
        current = snapshot()
        for key, (name, ticks, mem) in sorted(current.items()):
            old = previous.get(key)
            cpu = round(100 * (ticks - old[1]) / HZ / (now - previous_time), 2) if old else ""
            writer.writerow((round(now-start, 2), *key, name, cpu, mem.get("Rss", ""), mem.get("Pss", ""), mem.get("SwapPss", "")))
        sys.stdout.flush()
        previous, previous_time = current, now

if __name__ == "__main__":
    main()
