import os
import shutil
import time
import subprocess
import zipfile
import tarfile
from qsbackend import have
from fmlib.core import unique
from fmlib.jobs import Cancelled, job, tree_size

EXTS = {"zip": ".zip", "tar.gz": ".tar.gz", "tar.xz": ".tar.xz", "tar.bz2": ".tar.bz2", "7z": ".7z"}
TAR_MODES = {"tar.gz": "w:gz", "tar.xz": "w:xz", "tar.bz2": "w:bz2"}
STEMS = (".tar.gz", ".tar.xz", ".tar.bz2", ".tar.zst", ".tar.lz", ".tgz", ".txz", ".tbz2",
         ".zip", ".7z", ".rar", ".tar", ".gz", ".xz", ".bz2", ".zst", ".iso")


def _run_tool(cmd, j, cwd=None, size_of=None):
    proc = subprocess.Popen(cmd, cwd=cwd, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
    while proc.poll() is None:
        if j.cancel:
            proc.kill()
            raise Cancelled()
        time.sleep(0.2)
        if size_of:
            try:
                j.done = os.path.getsize(size_of)
            except OSError:
                pass
        j.progress()
    if proc.returncode != 0:
        raise RuntimeError(proc.stderr.read().decode("utf-8", "replace").strip()[:300])


def _zip_dir(zf, p, base, j):
    for root, dirs, files in os.walk(p):
        j.check()
        rel = os.path.relpath(root, base)
        if not files and not dirs:
            zf.writestr(rel + "/", "")
        for f in files:
            fp = os.path.join(root, f)
            j.check()
            try:
                zf.write(fp, os.path.join(rel, f))
                j.progress(os.lstat(fp).st_size, f)
            except OSError:
                pass


def _write_zip(paths, out, j, fmt):
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as zf:
        for p in paths:
            if os.path.isdir(p) and not os.path.islink(p):
                _zip_dir(zf, p, os.path.dirname(os.path.abspath(p)), j)
            else:
                zf.write(p, os.path.basename(p))
                j.progress(os.lstat(p).st_size, os.path.basename(p))


def _write_tar(paths, out, j, fmt):
    def filt(ti):
        j.check()
        if ti.isfile():
            j.progress(ti.size, os.path.basename(ti.name))
        return ti
    with tarfile.open(out, TAR_MODES.get(fmt, "w:gz")) as tf:
        for p in paths:
            tf.add(p, arcname=os.path.basename(p.rstrip("/")), filter=filt)


def _write_7z(paths, out, j, fmt):
    try:
        import py7zr
    except ImportError:
        py7zr = None
    if py7zr:
        with py7zr.SevenZipFile(out, "w") as z:
            for p in paths:
                j.check()
                z.writeall(p, os.path.basename(p.rstrip("/")))
                j.progress(tree_size([p]), os.path.basename(p))
        return
    cwd = os.path.dirname(os.path.abspath(paths[0]))
    names = [os.path.relpath(os.path.abspath(p), cwd) for p in paths]
    if have("7z"):
        cmd = ["7z", "a", "-y", out, "--"] + names
    elif have("bsdtar"):
        cmd = ["bsdtar", "--format", "7zip", "-cf", out, "--"] + names
    else:
        raise RuntimeError("for 7z install p7zip, libarchive (bsdtar) or python-py7zr")
    _run_tool(cmd, j, cwd=cwd, size_of=out)


def _writer(fmt):
    if fmt == "zip":
        return _write_zip
    if fmt.startswith("tar"):
        return _write_tar
    if fmt == "7z":
        return _write_7z
    raise ValueError("unsupported format: %s" % fmt)


def c_compress(rid, a):
    paths = a["paths"]
    fmt = a.get("format", "zip")
    dest = a.get("dest") or os.path.dirname(paths[0])
    name = a.get("name") or (os.path.basename(paths[0].rstrip("/")) if len(paths) == 1 else "Archivo")
    ext = EXTS.get(fmt, ".zip")
    if name.lower().endswith(ext):
        name = name[: -len(ext)]
    out = unique(dest, name + ext)
    j = job(rid, "compress", os.path.basename(out))
    j.total = tree_size(paths, j)
    try:
        _writer(fmt)(paths, out, j, fmt)
    except BaseException:
        try:
            os.unlink(out)
        except OSError:
            pass
        raise
    j.progress(force=True)
    return {"path": out}


def _has_py7zr():
    try:
        __import__("py7zr")
        return True
    except Exception:
        return False


def safe_target(target, member):
    dest = os.path.realpath(os.path.join(target, member))
    return dest == os.path.realpath(target) or dest.startswith(os.path.realpath(target) + os.sep)


def archive_stem(name):
    low = name.lower()
    for s in STEMS:
        if low.endswith(s) and len(low) > len(s):
            return name[: -len(s)]
    return name


def _extract_zip(path, target, j):
    with zipfile.ZipFile(path) as zf:
        infos = zf.infolist()
        j.total = sum(i.file_size for i in infos)
        for i in infos:
            j.check()
            if safe_target(target, i.filename):
                zf.extract(i, target)
                j.progress(i.file_size, os.path.basename(i.filename.rstrip("/")))


def _extract_tar(path, target, j):
    with tarfile.open(path, "r:*") as tf:
        members = tf.getmembers()
        j.total = sum(m.size for m in members)
        for m in members:
            j.check()
            if not safe_target(target, m.name):
                continue
            if hasattr(tarfile, "data_filter"):
                tf.extract(m, target, filter="data")
            else:
                tf.extract(m, target)
            j.progress(m.size, os.path.basename(m.name))


def _extract_py7zr(path, target, j):
    import py7zr
    with py7zr.SevenZipFile(path, "r") as z:
        names = [n for n in z.getnames() if safe_target(target, n)]
        j.total = len(names)
        z.extract(path=target, targets=names)
        j.progress(len(names))


def _extract_cli(path, target, j):
    if have("7z"):
        cmd = ["7z", "x", "-y", "-o" + target, path]
    elif have("bsdtar"):
        cmd = ["bsdtar", "-xf", path, "-C", target]
    elif path.lower().endswith(".rar") and have("unrar"):
        cmd = ["unrar", "x", "-o+", path, target + "/"]
    else:
        raise RuntimeError("unsupported format without 7z/bsdtar")
    _run_tool(cmd, j)


def _extractor(path):
    low = os.path.basename(path).lower()
    if low.endswith(".zip") and zipfile.is_zipfile(path):
        return _extract_zip
    if tarfile.is_tarfile(path) and not low.endswith(".zst"):
        return _extract_tar
    if low.endswith(".7z") and not have("7z") and not have("bsdtar") and _has_py7zr():
        return _extract_py7zr
    return _extract_cli


def c_extract(rid, a):
    path = a["path"]
    dest = a.get("dest") or os.path.dirname(path)
    name = os.path.basename(path)
    folder = a.get("mode", "folder") == "folder"
    target = unique(dest, archive_stem(name)) if folder else dest
    if folder:
        os.makedirs(target)
    j = job(rid, "extract", name)
    try:
        _extractor(path)(path, target, j)
    except BaseException:
        if folder:
            shutil.rmtree(target, ignore_errors=True)
        raise
    j.progress(force=True)
    return {"path": target}
