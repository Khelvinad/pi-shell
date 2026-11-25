import os
import time
import threading
from qsbackend import TRASH, emit

# Notifies when any media folder changes (directory mtime)
WATCH = {}
WATCH_LOCK = threading.Lock()


def c_watch(rid, a):
    with WATCH_LOCK:
        WATCH.clear()
        for d in a.get("dirs") or []:
            try:
                WATCH[d] = os.stat(d).st_mtime_ns
            except OSError:
                pass
        tf = os.path.join(TRASH, "files")
        try:
            WATCH[tf] = os.stat(tf).st_mtime_ns
        except OSError:
            pass
    return {}


def watcher():
    while True:
        time.sleep(2.0)
        with WATCH_LOCK:
            items = list(WATCH.items())
        changed = []
        for d, m in items:
            try:
                nm = os.stat(d).st_mtime_ns
            except OSError:
                nm = -1
            if nm != m:
                with WATCH_LOCK:
                    if d in WATCH:
                        WATCH[d] = nm
                changed.append(d)
        if changed:
            emit({"event": "changed", "dirs": changed,
                  "trash": os.path.join(TRASH, "files") in changed})
