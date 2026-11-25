import os
import stat
import time
import fnmatch
import hashlib
import pwd
import grp
from qsbackend import HOME, emit, have, run
from fmlib.core import THUMBS, category, entry
from fmlib.jobs import CANCEL

SKIP_DIRS = {".git", "node_modules", "__pycache__", ".cache", ".venv", "venv", ".npm", ".cargo"}
SKIP_ROOT = {"/proc", "/sys", "/dev", "/run", "/tmp", "/var/lib/docker"}


def _matcher(q):
    ql = q.lower()
    if any(ch in q for ch in "*?["):
        return lambda n: fnmatch.fnmatch(n.lower(), ql)
    toks = ql.split()
    return lambda n: all(t in n.lower() for t in toks)


def _scan_dir(d, hidden, match, stack, batch):
    scanned = found = 0
    try:
        it = os.scandir(d)
    except OSError:
        return 0, 0
    with it:
        for de in it:
            if not hidden and de.name.startswith("."):
                continue
            scanned += 1
            try:
                isdir = de.is_dir(follow_symlinks=False)
            except OSError:
                isdir = False
            e = entry(de.path, de.name) if match(de.name) else None
            if e:
                batch.append(e)
                found += 1
            if isdir and de.name not in SKIP_DIRS and de.path not in SKIP_ROOT:
                stack.append(de.path)
    return scanned, found


def c_search(rid, a):
    root = os.path.abspath(os.path.expanduser(a.get("root") or HOME))
    q = (a.get("query") or "").strip()
    if not q.lower().split():
        return {"count": 0, "truncated": False}
    hidden, limit, match = a.get("hidden", False), int(a.get("limit", 4000)), _matcher(q)
    stack, batch = [root], []
    found = scanned = 0
    last, truncated = time.time(), False
    while stack and rid not in CANCEL:
        s, f = _scan_dir(stack.pop(), hidden, match, stack, batch)
        scanned, found = scanned + s, found + f
        if batch and (len(batch) >= 150 or time.time() - last > 0.15):
            emit({"event": "search", "id": rid, "items": batch, "scanned": scanned})
            batch, last = [], time.time()
        if found >= limit:
            truncated = True
            break
    if batch:
        emit({"event": "search", "id": rid, "items": batch, "scanned": scanned})
    CANCEL.discard(rid)
    return {"count": found, "truncated": truncated, "scanned": scanned}


def c_props(rid, a):
    p = a["path"]
    lst = os.lstat(p)
    link = stat.S_ISLNK(lst.st_mode)
    try:
        st = os.stat(p)
    except OSError:
        st = lst
    btime = 0
    code, so, _ = run(["stat", "-c", "%W", p], 3)
    if code == 0:
        try:
            btime = int(so.strip())
        except ValueError:
            btime = 0
    mime = ""
    if have("file"):
        code, so, _ = run(["file", "-b", "-L", "--mime-type", p], 5)
        if code == 0:
            mime = so.strip()
    try:
        owner = pwd.getpwuid(st.st_uid).pw_name
    except KeyError:
        owner = str(st.st_uid)
    try:
        group = grp.getgrgid(st.st_gid).gr_name
    except KeyError:
        group = str(st.st_gid)
    d = stat.S_ISDIR(st.st_mode)
    name = os.path.basename(p.rstrip("/")) or p
    return {
        "path": p, "name": name, "dir": d, "link": link, "target": os.readlink(p) if link else "",
        "size": 0 if d else st.st_size, "mode": st.st_mode & 0o7777, "perm": stat.filemode(st.st_mode),
        "owner": owner, "group": group, "uid": st.st_uid, "gid": st.st_gid, "mine": st.st_uid == os.getuid(),
        "mtime": int(st.st_mtime), "atime": int(st.st_atime), "ctime": int(st.st_ctime), "btime": btime,
        "mime": mime, "cat": category(name, d, st.st_mode), "inode": st.st_ino,
        "readable": os.access(p, os.R_OK), "writable": os.access(p, os.W_OK),
    }


def c_du(rid, a):
    paths = a.get("paths") or [a["path"]]
    size = files = dirs = 0
    last = time.time()
    for p in paths:
        if os.path.isdir(p) and not os.path.islink(p):
            for root, ds, fs in os.walk(p):
                if rid in CANCEL:
                    CANCEL.discard(rid)
                    return {"size": size, "files": files, "dirs": dirs, "partial": True}
                dirs += len(ds)
                for f in fs:
                    try:
                        size += os.lstat(os.path.join(root, f)).st_size
                    except OSError:
                        pass
                files += len(fs)
                if time.time() - last > 0.25:
                    last = time.time()
                    emit({"event": "du", "id": rid, "size": size, "files": files, "dirs": dirs})
        else:
            try:
                size += os.lstat(p).st_size
                files += 1
            except OSError:
                pass
    return {"size": size, "files": files, "dirs": dirs, "partial": False}


def c_thumb(rid, a):
    p = a["path"]
    st = os.stat(p)
    key = hashlib.sha1(("%s:%s:%s" % (p, st.st_mtime, st.st_size)).encode()).hexdigest()
    out = os.path.join(THUMBS, key + ".jpg")
    if os.path.exists(out):
        return {"path": out}
    cat = category(os.path.basename(p), False, st.st_mode)
    if cat == "video" and have("ffmpeg"):
        for ss in ("3", "0"):
            run(["ffmpeg", "-nostdin", "-y", "-loglevel", "error", "-ss", ss, "-i", p, "-frames:v", "1",
                 "-vf", "scale=384:-2", out], 30)
            if os.path.exists(out) and os.path.getsize(out) > 0:
                break
    elif cat == "pdf" and have("pdftoppm"):
        run(["pdftoppm", "-jpeg", "-f", "1", "-l", "1", "-scale-to", "384", "-singlefile", p, out[:-4]], 30)
    if not os.path.exists(out):
        raise RuntimeError("no thumbnail")
    return {"path": out}


def c_peek(rid, a):
    p = a["path"]
    with open(p, "rb") as fh:
        b = fh.read(6000)
    if b"\0" in b:
        return {"text": "", "binary": True}
    t = b.decode("utf-8", "replace")
    return {"text": "\n".join(t.splitlines()[:150]), "binary": False}
