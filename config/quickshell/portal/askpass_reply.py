#!/usr/bin/env python3
"""Shell side of qs-askpass: password on stdin (one line) → check it with `sudo -S -k -v`;
if right, write it to the askpass FIFO (argv[1]) and exit 0, else exit 1. `--cancel` just releases
the waiting helper."""
import os
import signal
import subprocess
import sys


def to_fifo(path, text):
    signal.alarm(15)  # the helper re-opens the FIFO every 3 s
    fd = os.open(path, os.O_WRONLY)
    try:
        os.write(fd, text.encode())
    finally:
        os.close(fd)
        signal.alarm(0)


def main():
    fifo = sys.argv[-1]
    if not os.path.basename(os.path.dirname(fifo)) == "qs-askpass":
        sys.exit(2)
    if "--cancel" in sys.argv:
        try:
            to_fifo(fifo, "cancel\n")
        except Exception:
            pass
        return
    pw = sys.stdin.readline().rstrip("\n")
    env = dict(os.environ, LC_ALL="C")
    env.pop("SUDO_ASKPASS", None)
    try:
        # QS_ASKPASS_CHECK: test hook (a fake checker instead of sudo)
        check = os.environ.get("QS_ASKPASS_CHECK") or ""
        argv = [check] if check else ["sudo", "-S", "-k", "-v", "-p", ""]
        r = subprocess.run(argv, input=(pw + "\n").encode(), env=env,
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=40)
        ok = r.returncode == 0
    except Exception:
        ok = False
    if not ok:
        sys.exit(1)
    to_fifo(fifo, "ok\n" + pw + "\n")


if __name__ == "__main__":
    main()
