import os
import subprocess
import urllib.parse
from qsbackend import have, run
from fmlib.core import inside, unique
from fmlib.jobs import Cancelled, copy_any, job, remove_any, tree_size


def c_mkdir(rid, a):
    p = unique(a["dir"], a.get("name") or "Nueva carpeta") if not a.get("exact") else os.path.join(a["dir"], a["name"])
    os.mkdir(p)
    return {"path": p}


def c_touch(rid, a):
    p = unique(a["dir"], a.get("name") or "Nuevo archivo.txt")
    with open(p, "x"):
        pass
    return {"path": p}


def c_rename(rid, a):
    src = a["path"]
    name = a["name"].strip()
    if not name or "/" in name:
        raise ValueError("invalid name")
    dst = os.path.join(os.path.dirname(src), name)
    if os.path.lexists(dst) and os.path.realpath(dst) != os.path.realpath(src):
        raise FileExistsError("«%s» already exists" % name)
    os.rename(src, dst)
    return {"path": dst}


def _needs_copy(srcs, move, dev_dest):
    out = []
    for s in srcs:
        if move:
            try:
                if os.lstat(s).st_dev == dev_dest:
                    continue
            except OSError:
                continue
        out.append(s)
    return out


def _transfer(s, dst, j, move, name):
    if move:
        try:
            os.rename(s, dst)
            j.progress(cur=name)
            return
        except OSError as e:
            if e.errno != 18:
                raise
    copy_any(s, dst, j)
    if move:
        remove_any(s)


def _skip_reason(s, dest, move):
    if os.path.isdir(s) and not os.path.islink(s) and inside(dest, s):
        return "can't copy a folder into itself"
    if move and os.path.dirname(os.path.abspath(s)) == os.path.abspath(dest):
        return ""
    return None


def c_copy(rid, a, move=False):
    srcs = [s for s in a["paths"] if os.path.lexists(s)]
    dest = a["dest"]
    j = job(rid, "move" if move else "copy", os.path.basename(dest.rstrip("/")) or dest)
    errors, created = [], []
    try:
        dev_dest = os.stat(dest).st_dev
    except OSError as e:
        raise ValueError("invalid destination: %s" % e)
    j.total = tree_size(_needs_copy(srcs, move, dev_dest), j)
    for s in srcs:
        j.check()
        name = os.path.basename(s.rstrip("/"))
        why = _skip_reason(s, dest, move)
        if why is not None:
            if why:
                errors.append("%s: %s" % (name, why))
            continue
        dst = unique(dest, name)
        try:
            _transfer(s, dst, j, move, name)
            created.append(dst)
        except Cancelled:
            if os.path.lexists(dst):
                try:
                    remove_any(dst)
                except OSError:
                    pass
            raise
        except Exception as e:
            errors.append("%s: %s" % (name, e))
    j.progress(force=True)
    return {"created": created, "errors": errors}


def c_move(rid, a):
    return c_copy(rid, a, move=True)


def c_delete(rid, a):
    j = job(rid, "delete", "")
    j.total = len(a["paths"])
    errors = []
    for p in a["paths"]:
        j.check()
        try:
            remove_any(p)
        except Exception as e:
            errors.append("%s: %s" % (os.path.basename(p), e))
        j.progress(1, os.path.basename(p))
    return {"errors": errors}


def c_chmod(rid, a):
    p = a["path"]
    mode = int(a["mode"]) & 0o7777
    os.chmod(p, mode)
    errors = 0
    if a.get("recursive") and os.path.isdir(p) and not os.path.islink(p):
        for root, dirs, files in os.walk(p):
            for d in dirs:
                try:
                    os.chmod(os.path.join(root, d), mode)
                except OSError:
                    errors += 1
            for f in files:
                fp = os.path.join(root, f)
                try:
                    if os.path.islink(fp):
                        continue
                    orig = os.lstat(fp).st_mode
                    os.chmod(fp, mode if orig & 0o111 else mode & ~0o111)
                except OSError:
                    errors += 1
    return {"errors": errors}


def c_clip_set(rid, a):
    if not have("wl-copy"):
        return {}
    uris = "".join("file://" + urllib.parse.quote(p) + "\r\n" for p in a["paths"])
    try:
        subprocess.Popen(["wl-copy", "--type", "text/uri-list"], stdin=subprocess.PIPE,
                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).communicate(uris.encode(), timeout=3)
    except Exception:
        pass
    return {}


def c_clip_get(rid, a):
    if not have("wl-paste"):
        return {"paths": []}
    code, so, _ = run(["wl-paste", "--list-types"], 3)
    if code != 0 or "text/uri-list" not in so:
        return {"paths": []}
    code, so, _ = run(["wl-paste", "-n", "-t", "text/uri-list"], 3)
    paths = []
    for line in so.splitlines():
        line = line.strip()
        if line.startswith("file://"):
            pp = urllib.parse.unquote(urllib.parse.urlparse(line).path)
            if os.path.lexists(pp):
                paths.append(pp)
    return {"paths": paths}
