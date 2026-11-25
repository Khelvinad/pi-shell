import os
import shutil
import time
from qsbackend import emit


class Cancelled(Exception):
    pass


class Job:
    def __init__(self, rid, kind, label):
        self.rid, self.kind, self.label = rid, kind, label
        self.cancel = False
        self.done = 0
        self.total = 0
        self.cur = ""
        self._last = 0.0

    def check(self):
        if self.cancel:
            raise Cancelled()

    def progress(self, add=0, cur=None, force=False):
        self.done += add
        if cur is not None:
            self.cur = cur
        now = time.time()
        if force or now - self._last > 0.12:
            self._last = now
            emit({"event": "job", "id": self.rid, "kind": self.kind, "label": self.label,
                  "done": self.done, "total": self.total, "cur": self.cur})

JOBS = {}
CANCEL = set()


def job(rid, kind, label):
    j = Job(rid, kind, label)
    JOBS[rid] = j
    j.progress(force=True)
    return j


def tree_size(paths, j=None):
    total = 0
    for p in paths:
        try:
            if os.path.islink(p):
                continue
            if os.path.isdir(p):
                for root, _dirs, files in os.walk(p):
                    if j:
                        j.check()
                    for f in files:
                        try:
                            total += os.lstat(os.path.join(root, f)).st_size
                        except OSError:
                            pass
            else:
                total += os.path.getsize(p)
        except OSError:
            pass
    return total


def copy_file(src, dst, j):
    with open(src, "rb") as fi, open(dst, "wb") as fo:
        while True:
            j.check()
            b = fi.read(1 << 20)
            if not b:
                break
            fo.write(b)
            j.progress(len(b), os.path.basename(src))
    try:
        shutil.copystat(src, dst)
    except OSError:
        pass


def copy_any(src, dst, j):
    j.check()
    if os.path.islink(src):
        os.symlink(os.readlink(src), dst)
    elif os.path.isdir(src):
        os.mkdir(dst)
        with os.scandir(src) as it:
            for de in it:
                copy_any(de.path, os.path.join(dst, de.name), j)
        try:
            shutil.copystat(src, dst)
        except OSError:
            pass
    else:
        copy_file(src, dst, j)


def remove_any(p):
    if os.path.islink(p) or not os.path.isdir(p):
        os.unlink(p)
    else:
        shutil.rmtree(p)
