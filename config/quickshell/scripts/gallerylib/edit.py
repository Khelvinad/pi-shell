import os
import time
import shutil
import subprocess
from qsbackend import emit, have, trash_one
from gallerylib.core import CACHE, run, unique
from gallerylib.media import c_vinfo


def edited_name(src, ext=None):
    d = os.path.dirname(src)
    n = os.path.basename(src)
    i = n.rfind(".")
    base, e = (n[:i], n[i:]) if i > 0 else (n, "")
    if ext:
        e = ext
    return unique(d, "%s (editado)%s" % (base, e))


def c_image_finalize(rid, a):
    tmp = a["tmp"]
    src = a["src"]
    replace = bool(a.get("replace"))
    crop = a.get("crop")
    ext = os.path.splitext(src)[1].lower()
    if ext not in (".png", ".jpg", ".jpeg", ".webp", ".bmp"):
        ext = ".png"
    out = src if (replace and os.path.splitext(src)[1].lower() == ext) else edited_name(src, ext)
    work = out + ".qs-tmp" + ext
    vf = []
    if crop:
        x, y, w, h = (max(0, int(round(crop[k]))) for k in ("x", "y", "w", "h"))
        vf.append("crop=%d:%d:%d:%d" % (max(1, w), max(1, h), x, y))
    if not vf and ext == ".png":
        shutil.copyfile(tmp, work)
    else:
        if not have("ffmpeg"):
            raise RuntimeError("ffmpeg is not installed (needed to crop / convert)")
        cmd = ["ffmpeg", "-nostdin", "-y", "-loglevel", "error", "-i", tmp]
        if vf:
            cmd += ["-vf", ",".join(vf)]
        if ext in (".jpg", ".jpeg"):
            cmd += ["-q:v", "2"]
        elif ext == ".webp":
            cmd += ["-quality", "92"]
        cmd += ["-frames:v", "1", "-update", "1", work]
        code, _o, err = run(cmd, 120)
        if code != 0 or not os.path.exists(work):
            raise RuntimeError(err.strip()[:300] or "ffmpeg failed")
    os.replace(work, out)
    try:
        os.unlink(tmp)
    except OSError:
        pass
    return {"path": out}

JOBS = {}


def _trim_range(rid, src, a):
    start = max(0.0, float(a.get("start") or 0))
    end = float(a.get("end") or 0)
    dur = float(c_vinfo(rid, {"path": src}).get("dur") or 0)
    if end <= 0 or (dur and end > dur):
        end = dur
    return start, max(0.05, end - start) if end else 0


def _ffmpeg_cmd(src, out, start, length, crop):
    cmd = ["ffmpeg", "-nostdin", "-y", "-loglevel", "error", "-progress", "pipe:1", "-nostats"]
    if start > 0:
        cmd += ["-ss", "%.3f" % start]
    cmd += ["-i", src]
    if length:
        cmd += ["-t", "%.3f" % length]
    vf = []
    if crop:
        x, y, w, h = (int(round(float(crop[k]))) for k in ("x", "y", "w", "h"))
        w, h = max(2, w - w % 2), max(2, h - h % 2)
        vf.append("crop=%d:%d:%d:%d" % (w, h, max(0, x), max(0, y)))
    vf.append("format=yuv420p")
    return cmd + ["-vf", ",".join(vf), "-c:v", "libx264", "-preset", "veryfast", "-crf", "20",
                  "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", out]


def _follow_progress(proc, j, rid, length):
    last = 0.0
    for raw in proc.stdout:
        if j["cancel"]:
            proc.kill()
            break
        line = raw.decode("utf-8", "replace").strip()
        if not (line.startswith("out_time_us=") or line.startswith("out_time_ms=")):
            continue
        try:
            t = int(line.split("=", 1)[1]) / 1e6
        except ValueError:
            continue
        now = time.time()
        if length and now - last > 0.15:
            last = now
            emit({"event": "job", "id": rid, "progress": max(0.0, min(1.0, t / length))})
    proc.wait()


def _discard(p):
    try:
        os.unlink(p)
    except OSError:
        pass


def _run_ffmpeg(cmd, rid, length, out):
    j = {"cancel": False}
    JOBS[rid] = j
    proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    try:
        _follow_progress(proc, j, rid, length)
    finally:
        JOBS.pop(rid, None)
    if j["cancel"]:
        _discard(out)
        raise RuntimeError("cancelled")
    if proc.returncode != 0 or not os.path.exists(out):
        err = proc.stderr.read().decode("utf-8", "replace").strip()
        _discard(out)
        raise RuntimeError(err[-300:] or "ffmpeg failed")


def c_video_edit(rid, a):
    if not have("ffmpeg"):
        raise RuntimeError("ffmpeg is not installed")
    src = a["path"]
    replace = bool(a.get("replace"))
    start, length = _trim_range(rid, src, a)
    out_final = src if replace and src.lower().endswith(".mp4") else edited_name(src, ".mp4")
    out = out_final + ".qs-tmp.mp4"
    _run_ffmpeg(_ffmpeg_cmd(src, out, start, length, a.get("crop")), rid, length, out)
    os.replace(out, out_final)
    if replace and out_final != src:
        try:
            trash_one(src)
        except Exception:
            pass
    emit({"event": "job", "id": rid, "progress": 1.0})
    return {"path": out_final}


def c_tmp_path(rid, a):
    d = os.path.join(CACHE, "tmp")
    os.makedirs(d, exist_ok=True)
    return {"path": os.path.join(d, "edit-%d-%d.png" % (os.getpid(), int(time.time() * 1000)))}


def c_rename(rid, a):
    src = a["path"]
    name = (a.get("name") or "").strip()
    if not name or "/" in name:
        raise ValueError("invalid name")
    dst = os.path.join(os.path.dirname(src), name)
    if os.path.lexists(dst):
        raise FileExistsError("«%s» already exists" % name)
    os.rename(src, dst)
    return {"path": dst}
