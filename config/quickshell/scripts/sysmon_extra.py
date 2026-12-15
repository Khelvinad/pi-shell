#!/usr/bin/env python3
"""One-shot system sample for the monitor bulge (frame/Mon*.qml), printed as one JSON line.

Samples /proc twice, 0.5 s apart, to get real (not lifetime-average) CPU usage per core and per
process. Processes are grouped by name (all "firefox" processes count as one).
  cores   per-core busy %          load   1/5/15 min load average
  mhz     mean core clock          swap   used/total MiB      memTotal  MiB
  procsCpu / procsMem  top 6 by CPU % (of the whole machine) / by resident memory (MiB)
"""
import json
import os
import time

INTERVAL = 0.5


def cpu_times():
    cores = []
    with open("/proc/stat") as f:
        for line in f:
            if line.startswith("cpu") and line[3].isdigit():
                v = [int(x) for x in line.split()[1:9]]
                idle = v[3] + v[4]
                cores.append((sum(v), idle))
    return cores


def proc_ticks():
    out = {}
    for pid in os.listdir("/proc"):
        if not pid.isdigit():
            continue
        try:
            with open(f"/proc/{pid}/stat") as f:
                s = f.read()
            # comm is in parentheses and may contain spaces
            name = s[s.index("(") + 1:s.rindex(")")]
            rest = s[s.rindex(")") + 2:].split()
            ticks = int(rest[11]) + int(rest[12])      # utime + stime
            rss = int(rest[21]) * os.sysconf("SC_PAGE_SIZE")
            out[pid] = (name, ticks, rss)
        except (OSError, ValueError, IndexError):
            pass
    return out


def main():
    c0, p0 = cpu_times(), proc_ticks()
    t0 = time.monotonic()
    time.sleep(INTERVAL)
    c1, p1 = cpu_times(), proc_ticks()
    dt = time.monotonic() - t0

    cores = []
    for (a_tot, a_idle), (b_tot, b_idle) in zip(c0, c1):
        d = b_tot - a_tot
        cores.append(round(100 * (d - (b_idle - a_idle)) / d) if d > 0 else 0)

    hz = os.sysconf("SC_CLK_TCK")
    ncpu = max(1, len(cores))
    by_cpu, by_mem = {}, {}
    for pid, (name, ticks, rss) in p1.items():
        prev = p0.get(pid)
        if prev and prev[0] == name:
            pct = (ticks - prev[1]) / hz / dt * 100 / ncpu
            by_cpu[name] = by_cpu.get(name, 0) + pct
        by_mem[name] = by_mem.get(name, 0) + rss
    me = "python3"
    by_cpu.pop(me, None)
    procs_cpu = sorted(by_cpu.items(), key=lambda x: -x[1])[:6]
    procs_mem = sorted(by_mem.items(), key=lambda x: -x[1])[:6]

    mem = {}
    with open("/proc/meminfo") as f:
        for line in f:
            k, v = line.split(":", 1)
            mem[k] = int(v.split()[0])
    mhz = []
    try:
        with open("/proc/cpuinfo") as f:
            mhz = [float(l.split(":")[1]) for l in f if l.startswith("cpu MHz")]
    except OSError:
        pass
    with open("/proc/loadavg") as f:
        load = [float(x) for x in f.read().split()[:3]]

    print(json.dumps({
        "cores": cores,
        "load": load,
        "mhz": round(sum(mhz) / len(mhz)) if mhz else -1,
        "swapUsed": (mem.get("SwapTotal", 0) - mem.get("SwapFree", 0)) // 1024,
        "swapTotal": mem.get("SwapTotal", 0) // 1024,
        "memTotal": mem.get("MemTotal", 0) // 1024,
        "procsCpu": [{"name": n, "v": round(v, 1)} for n, v in procs_cpu],
        "procsMem": [{"name": n, "v": round(v / 1048576)} for n, v in procs_mem],
    }))


if __name__ == "__main__":
    main()
