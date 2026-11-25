"""Shared helpers for the line-delimited JSON backends."""
import json
import os
import shutil
import subprocess
import sys
import threading
import datetime
import urllib.parse

HOME = os.path.expanduser("~")
TRASH = os.path.join(os.environ.get("XDG_DATA_HOME", os.path.join(HOME, ".local", "share")), "Trash")
_out = threading.Lock()


def emit(o):
    line = json.dumps(o, ensure_ascii=False, separators=(",", ":"), default=str)
    with _out:
        try:
            sys.stdout.write(line + "\n")
            sys.stdout.flush()
        except BrokenPipeError:
            os._exit(0)


def have(b):
    return shutil.which(b) is not None


def run(cmd, timeout=20, inp=None):
    try:
        r = subprocess.run(cmd, capture_output=True, timeout=timeout, input=inp)
        return r.returncode, r.stdout.decode("utf-8", "replace"), r.stderr.decode("utf-8", "replace")
    except Exception as e:
        return 1, "", str(e)


def trash_one(p):
    files = os.path.join(TRASH, "files")
    info = os.path.join(TRASH, "info")
    os.makedirs(files, exist_ok=True)
    os.makedirs(info, exist_ok=True)
    ap = os.path.abspath(p)
    same_dev = os.lstat(ap).st_dev == os.stat(files).st_dev
    if not same_dev and have("gio"):
        code, _o, err = run(["gio", "trash", "--", ap], 60)
        if code != 0:
            raise OSError(err.strip() or "gio trash failed")
        return
    name = os.path.basename(ap.rstrip("/"))
    base = name
    i = 1
    while True:
        try:
            fd = os.open(os.path.join(info, base + ".trashinfo"), os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
            break
        except FileExistsError:
            i += 1
            base = "%s.%d" % (name, i)
    with os.fdopen(fd, "w") as fh:
        fh.write("[Trash Info]\nPath=%s\nDeletionDate=%s\n" % (
            urllib.parse.quote(ap), datetime.datetime.now().strftime("%Y-%m-%dT%H:%M:%S")))
    try:
        if same_dev:
            os.rename(ap, os.path.join(files, base))
        else:
            shutil.move(ap, os.path.join(files, base))
    except Exception:
        os.unlink(os.path.join(info, base + ".trashinfo"))
        raise
