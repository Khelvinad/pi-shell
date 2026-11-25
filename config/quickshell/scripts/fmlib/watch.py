import os
import json
import threading
import time
from qsbackend import TRASH, emit
from fmlib.core import PREFS


def c_prefs_load(rid, a):
    try:
        with open(PREFS) as fh:
            return json.load(fh)
    except (OSError, ValueError):
        return {}


def c_prefs_save(rid, a):
    os.makedirs(os.path.dirname(PREFS), exist_ok=True)
    tmp = PREFS + ".tmp"
    with open(tmp, "w") as fh:
        json.dump(a.get("prefs") or {}, fh, ensure_ascii=False, indent=1)
    os.replace(tmp, PREFS)
    return {}

WATCH = {}
WATCH_LOCK = threading.Lock()


def mtime_ns(p):
    try:
        return os.stat(p).st_mtime_ns
    except OSError:
        return -1


def c_watch(rid, a):
    paths = [p for p in (a.get("paths") or []) if p and not p.startswith("trash://")]
    if any(p.startswith("trash://") for p in (a.get("paths") or [])):
        paths.append(os.path.join(TRASH, "files"))
    with WATCH_LOCK:
        old = dict(WATCH)
        WATCH.clear()
        for p in paths:
            WATCH[p] = old.get(p, mtime_ns(p))
    return {}


def watcher():
    while True:
        time.sleep(1.2)
        with WATCH_LOCK:
            items = list(WATCH.items())
        for p, m in items:
            nm = mtime_ns(p)
            if nm != m:
                with WATCH_LOCK:
                    if p in WATCH:
                        WATCH[p] = nm
                emit({"event": "changed", "path": "trash://" if p == os.path.join(TRASH, "files") else p})
