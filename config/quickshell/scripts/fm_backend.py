#!/usr/bin/env python3
# File explorer backend (FileExplorer.qml), line-delimited JSON over stdin/stdout.

import os
import sys
import json
import threading
from concurrent.futures import ThreadPoolExecutor
from qsbackend import emit
from fmlib.archive import c_compress, c_extract
from fmlib.core import THUMBS
from fmlib.fileops import c_chmod, c_clip_get, c_clip_set, c_copy, c_delete, c_mkdir, c_move, c_rename, c_touch
from fmlib.info import c_du, c_peek, c_props, c_search, c_thumb
from fmlib.meta import c_meta
from fmlib.jobs import CANCEL, Cancelled, JOBS
from fmlib.places import c_list, c_mount, c_own, c_places, c_unmount
from fmlib import devices as gdev
from fmlib.trash import c_trash, c_trash_list, c_trash_purge, c_trash_restore
from fmlib.watch import c_prefs_load, c_prefs_save, c_watch, watcher

CMDS = {
    "list": c_list, "places": c_places, "mkdir": c_mkdir, "touch": c_touch, "rename": c_rename,
    "copy": c_copy, "move": c_move, "delete": c_delete, "trash": c_trash, "trash_list": c_trash_list,
    "trash_restore": c_trash_restore, "trash_purge": c_trash_purge, "compress": c_compress,
    "extract": c_extract, "search": c_search, "props": c_props, "du": c_du, "meta": c_meta,
    "chmod": c_chmod, "thumb": c_thumb, "peek": c_peek, "clip_set": c_clip_set, "clip_get": c_clip_get,
    "mount": c_mount, "unmount": c_unmount, "own": c_own, "prefs_load": c_prefs_load, "prefs_save": c_prefs_save,
    "watch": c_watch,
}

POOL = ThreadPoolExecutor(max_workers=6)
THUMB_POOL = ThreadPoolExecutor(max_workers=2)


def execute(fn, rid, a):
    try:
        data = fn(rid, a)
        emit({"id": rid, "ok": True, "data": data})
    except Cancelled:
        emit({"id": rid, "ok": False, "error": "cancelled"})
    except Exception as e:
        emit({"id": rid, "ok": False, "error": str(e) or e.__class__.__name__})
    finally:
        JOBS.pop(rid, None)


def main():
    os.makedirs(THUMBS, exist_ok=True)
    threading.Thread(target=watcher, daemon=True).start()
    gdev.start()
    for line in sys.stdin:
        line = line.strip()
        if not line:
            continue
        try:
            req = json.loads(line)
        except ValueError:
            continue
        rid = req.get("id")
        cmd = req.get("cmd")
        a = req.get("args") or {}
        if cmd == "cancel":
            target = a.get("job")
            j = JOBS.get(target)
            if j:
                j.cancel = True
            CANCEL.add(target)
            emit({"id": rid, "ok": True, "data": {}})
            continue
        fn = CMDS.get(cmd)
        if not fn:
            emit({"id": rid, "ok": False, "error": "comando desconocido: %s" % cmd})
            continue
        (THUMB_POOL if cmd in ("thumb", "meta") else POOL).submit(execute, fn, rid, a)
    os._exit(0)

if __name__ == "__main__":
    main()
