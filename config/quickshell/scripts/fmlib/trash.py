import os
import shutil
import urllib.parse
import datetime
from qsbackend import HOME, TRASH, trash_one
from fmlib.core import entry, fs_usage, unique
from fmlib.jobs import job, remove_any


def c_trash(rid, a):
    errors = []
    for p in a["paths"]:
        try:
            trash_one(p)
        except Exception as e:
            errors.append("%s: %s" % (os.path.basename(p), e))
    return {"errors": errors}


def c_trash_list(rid, a):
    info = os.path.join(TRASH, "info")
    files = os.path.join(TRASH, "files")
    items = []
    try:
        names = os.listdir(info)
    except OSError:
        names = []
    for f in names:
        if not f.endswith(".trashinfo"):
            continue
        tid = f[:-10]
        orig, date = "", ""
        try:
            with open(os.path.join(info, f)) as fh:
                for line in fh:
                    if line.startswith("Path="):
                        orig = urllib.parse.unquote(line[5:].strip())
                    elif line.startswith("DeletionDate="):
                        date = line[13:].strip()
        except OSError:
            continue
        e = entry(os.path.join(files, tid), os.path.basename(orig) or tid)
        if not e:
            continue
        e["tid"] = tid
        e["orig"] = orig
        try:
            e["del"] = int(datetime.datetime.fromisoformat(date).timestamp())
        except ValueError:
            e["del"] = e["m"]
        items.append(e)
    free, total = fs_usage(TRASH if os.path.isdir(TRASH) else HOME)
    return {"path": "trash://", "items": items, "free": free, "total": total, "writable": False}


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
    if ids is None:
        try:
            ids = [f[:-10] for f in os.listdir(os.path.join(TRASH, "info")) if f.endswith(".trashinfo")]
        except OSError:
            ids = []
        try:
            for f in os.listdir(os.path.join(TRASH, "files")):
                if f not in ids:
                    ids.append(f)
        except OSError:
            pass
    j = job(rid, "delete", "")
    j.total = len(ids)
    errors = []
    for tid in ids:
        j.check()
        fp = os.path.join(TRASH, "files", tid)
        try:
            if os.path.lexists(fp):
                remove_any(fp)
            ip = os.path.join(TRASH, "info", tid + ".trashinfo")
            if os.path.exists(ip):
                os.unlink(ip)
        except Exception as e:
            errors.append("%s: %s" % (tid, e))
        j.progress(1, tid)
    return {"errors": errors}
