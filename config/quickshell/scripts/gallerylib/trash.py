import os
import shutil
import urllib.parse
import datetime
from qsbackend import TRASH, trash_one
from gallerylib.core import kind_of, unique


def c_trash(rid, a):
    errors = []
    for p in a["paths"]:
        try:
            trash_one(p)
        except Exception as e:
            errors.append("%s: %s" % (os.path.basename(p), e))
    return {"errors": errors}


def _read_trashinfo(path):
    orig, date = "", ""
    with open(path) as fh:
        for line in fh:
            if line.startswith("Path="):
                orig = urllib.parse.unquote(line[5:].strip())
            elif line.startswith("DeletionDate="):
                date = line[13:].strip()
    return orig, date


def _trash_item(info, files, f):
    tid = f[:-10]
    try:
        orig, date = _read_trashinfo(os.path.join(info, f))
    except OSError:
        return None
    name = os.path.basename(orig) or tid
    k = kind_of(name) or kind_of(tid)
    fp = os.path.join(files, tid)
    try:
        st = os.stat(fp) if k else None
    except OSError:
        return None
    if not k or os.path.isdir(fp):
        return None
    try:
        deleted = int(datetime.datetime.fromisoformat(date).timestamp())
    except ValueError:
        deleted = int(st.st_mtime)
    return {"p": fp, "n": name, "k": k, "m": int(st.st_mtime), "s": st.st_size,
            "d": os.path.dirname(orig), "a": os.path.basename(os.path.dirname(orig)),
            "tid": tid, "orig": orig, "del": deleted}


def c_trash_list(rid, a):
    info, files = os.path.join(TRASH, "info"), os.path.join(TRASH, "files")
    try:
        names = os.listdir(info)
    except OSError:
        names = []
    items = [it for it in (_trash_item(info, files, f) for f in names if f.endswith(".trashinfo")) if it]
    items.sort(key=lambda e: -e["del"])
    return {"items": items}


def c_trash_restore(rid, a):
    errors, restored = [], []
    for tid in a["ids"]:
        ip = os.path.join(TRASH, "info", tid + ".trashinfo")
        fp = os.path.join(TRASH, "files", tid)
        try:
            orig = ""
            with open(ip) as fh:
                for line in fh:
                    if line.startswith("Path="):
                        orig = urllib.parse.unquote(line[5:].strip())
            if not orig:
                raise ValueError("unknown original path")
            os.makedirs(os.path.dirname(orig), exist_ok=True)
            dst = unique(os.path.dirname(orig), os.path.basename(orig))
            shutil.move(fp, dst)
            os.unlink(ip)
            restored.append(dst)
        except Exception as e:
            errors.append("%s: %s" % (tid, e))
    return {"restored": restored, "errors": errors}


def c_trash_purge(rid, a):
    ids = a.get("ids")
    if ids is None:   # empty only the media files from the trash
        ids = [e["tid"] for e in c_trash_list(rid, {})["items"]]
    errors = []
    for tid in ids:
        fp = os.path.join(TRASH, "files", tid)
        try:
            if os.path.lexists(fp):
                if os.path.isdir(fp) and not os.path.islink(fp):
                    shutil.rmtree(fp)
                else:
                    os.unlink(fp)
            ip = os.path.join(TRASH, "info", tid + ".trashinfo")
            if os.path.exists(ip):
                os.unlink(ip)
        except Exception as e:
            errors.append("%s: %s" % (tid, e))
    return {"errors": errors}
