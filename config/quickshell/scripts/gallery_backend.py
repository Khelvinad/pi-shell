#!/usr/bin/env python3
# Gallery backend (Gallery.qml), line-delimited JSON over stdin/stdout.

import os
import sys
import json
import threading
from concurrent.futures import ThreadPoolExecutor
from qsbackend import emit
from gallerylib.core import THUMBS
from gallerylib.edit import JOBS, c_image_finalize, c_rename, c_tmp_path, c_video_edit
from gallerylib.library import c_prefs_load, c_prefs_save, c_scan
from gallerylib.media import c_clip_image, c_props, c_thumb, c_vinfo
from gallerylib.trash import c_trash, c_trash_list, c_trash_purge, c_trash_restore
from gallerylib.watch import c_watch, watcher

CMDS = {
    "scan": c_scan, "thumb": c_thumb, "vinfo": c_vinfo, "trash": c_trash, "trash_list": c_trash_list,
    "trash_restore": c_trash_restore, "trash_purge": c_trash_purge, "image_finalize": c_image_finalize,
    "video_edit": c_video_edit, "tmp_path": c_tmp_path, "rename": c_rename, "props": c_props,
    "clip_image": c_clip_image, "prefs_load": c_prefs_load, "prefs_save": c_prefs_save, "watch": c_watch,
}

POOL = ThreadPoolExecutor(max_workers=4)
THUMB_POOL = ThreadPoolExecutor(max_workers=3)
EDIT_POOL = ThreadPoolExecutor(max_workers=1)


def execute(fn, rid, a):
    try:
        emit({"id": rid, "ok": True, "data": fn(rid, a)})
    except Exception as e:
        emit({"id": rid, "ok": False, "error": str(e) or e.__class__.__name__})


def main():
    os.makedirs(THUMBS, exist_ok=True)
    threading.Thread(target=watcher, daemon=True).start()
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
            j = JOBS.get(a.get("job"))
            if j:
                j["cancel"] = True
            emit({"id": rid, "ok": True, "data": {}})
            continue
        fn = CMDS.get(cmd)
        if not fn:
            emit({"id": rid, "ok": False, "error": "comando desconocido: %s" % cmd})
            continue
        pool = THUMB_POOL if cmd in ("thumb", "vinfo") else (EDIT_POOL if cmd in ("video_edit", "image_finalize") else POOL)
        pool.submit(execute, fn, rid, a)
    os._exit(0)

if __name__ == "__main__":
    main()
