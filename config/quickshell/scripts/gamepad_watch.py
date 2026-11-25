#!/usr/bin/env python3
"""Prints a line (at most once per second) whenever a gamepad is used; the compositor never sees these."""
import fcntl
import os
import re
import select
import struct
import sys
import time

EVENT = struct.Struct("llHHi")
EV_KEY, EV_ABS = 1, 3


def eviocgabs(code):
    return (2 << 30) | (24 << 16) | (ord("E") << 8) | (0x40 + code)


def gamepad_nodes():
    try:
        text = open("/proc/bus/input/devices").read()
    except OSError:
        return []
    nodes = []
    for block in text.split("\n\n"):
        m = re.search(r"^H: Handlers=(.*)$", block, re.M)
        if m and re.search(r"\bjs\d+", m.group(1)):
            ev = re.search(r"\b(event\d+)", m.group(1))
            if ev:
                nodes.append("/dev/input/" + ev.group(1))
    return nodes


class Pad:
    def __init__(self, path):
        self.fd = os.open(path, os.O_RDONLY | os.O_NONBLOCK)
        self.ref, self.span = {}, {}

    def axis_span(self, code):
        if code not in self.span:
            try:
                info = struct.unpack("6i", fcntl.ioctl(self.fd, eviocgabs(code), bytes(24)))
                self.span[code] = max(1, info[2] - info[1])
            except OSError:
                self.span[code] = 2
        return self.span[code]

    def active(self):
        try:
            data = os.read(self.fd, EVENT.size * 64)
        except BlockingIOError:
            return False
        hit = False
        for i in range(0, len(data) - EVENT.size + 1, EVENT.size):
            _, _, etype, code, value = EVENT.unpack_from(data, i)
            if etype == EV_KEY:
                hit = True
            elif etype == EV_ABS:
                last = self.ref.setdefault(code, value)
                if abs(value - last) > 0.2 * self.axis_span(code):
                    self.ref[code] = value
                    hit = True
        return hit


def main():
    pads, last_emit = {}, 0.0
    while os.getppid() != 1:
        for path in gamepad_nodes():
            if path not in pads:
                try:
                    pads[path] = Pad(path)
                except OSError:
                    pass
        if not pads:
            time.sleep(10)
            continue
        ready, _, _ = select.select([p.fd for p in pads.values()], [], [], 10)
        for path, pad in list(pads.items()):
            if pad.fd not in ready:
                continue
            try:
                hit = pad.active()
            except OSError:
                os.close(pad.fd)
                del pads[path]
                continue
            if hit and time.monotonic() - last_emit > 1:
                last_emit = time.monotonic()
                print("pad", flush=True)


if __name__ == "__main__":
    try:
        main()
    except (KeyboardInterrupt, BrokenPipeError):
        sys.exit(0)
