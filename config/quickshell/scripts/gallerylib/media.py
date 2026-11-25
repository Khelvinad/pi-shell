import os
import json
import hashlib
import threading
import subprocess
import urllib.parse
from qsbackend import have
from gallerylib.core import INFO_CACHE, THUMBS, kind_of, run

_info_lock = threading.Lock()
_info = None


def info_cache():
    global _info
    if _info is None:
        try:
            with open(INFO_CACHE) as fh:
                _info = json.load(fh)
        except (OSError, ValueError):
            _info = {}
    return _info


def save_info_cache():
    with _info_lock:
        try:
            tmp = INFO_CACHE + ".tmp"
            with open(tmp, "w") as fh:
                json.dump(_info or {}, fh)
            os.replace(tmp, INFO_CACHE)
        except OSError:
            pass

_save_timer = None


def schedule_info_save():
    global _save_timer
    if _save_timer:
        _save_timer.cancel()
    _save_timer = threading.Timer(2.0, save_info_cache)
    _save_timer.daemon = True
    _save_timer.start()


def key_for(p, st):
    return hashlib.sha1(("%s:%s:%s" % (p, st.st_mtime, st.st_size)).encode()).hexdigest()


def probe(p):
    if not have("ffprobe"):
        return {}
    code, so, _ = run(["ffprobe", "-v", "quiet", "-print_format", "json", "-show_format", "-show_streams", p], 20)
    if code != 0:
        return {}
    try:
        d = json.loads(so)
    except ValueError:
        return {}
    res = {"dur": float((d.get("format") or {}).get("duration") or 0)}
    for s in d.get("streams", []):
        if s.get("codec_type") == "video" and "w" not in res:
            w, h = int(s.get("width") or 0), int(s.get("height") or 0)
            rot = 0
            try:
                rot = int((s.get("tags") or {}).get("rotate") or 0)
            except ValueError:
                pass
            for sd in s.get("side_data_list") or []:
                if "rotation" in sd:
                    try:
                        rot = int(sd["rotation"])
                    except (TypeError, ValueError):
                        pass
            if abs(rot) % 180 == 90:
                w, h = h, w
            res["w"], res["h"] = w, h
        if s.get("codec_type") == "audio":
            res["audio"] = True
    return res


def c_vinfo(rid, a):
    p = a["path"]
    st = os.stat(p)
    k = key_for(p, st)
    c = info_cache()
    with _info_lock:
        if k in c:
            return c[k]
    r = probe(p)
    with _info_lock:
        c[k] = r
    schedule_info_save()
    return r


def c_thumb(rid, a):
    p = a["path"]
    st = os.stat(p)
    k = key_for(p, st)
    out = os.path.join(THUMBS, k + ".jpg")
    info = c_vinfo(rid, a)
    if not os.path.exists(out):
        if not have("ffmpeg"):
            raise RuntimeError("ffmpeg is not installed")
        dur = info.get("dur") or 0
        for ss in ([str(min(3.0, dur * 0.3))] if dur else []) + ["0"]:
            run(["ffmpeg", "-nostdin", "-y", "-loglevel", "error", "-ss", ss, "-i", p, "-frames:v", "1",
                 "-vf", "scale=480:-2", "-q:v", "4", out], 40)
            if os.path.exists(out) and os.path.getsize(out) > 0:
                break
    if not os.path.exists(out):
        raise RuntimeError("no thumbnail")
    return {"path": out, "dur": info.get("dur", 0), "w": info.get("w", 0), "h": info.get("h", 0)}


def c_props(rid, a):
    p = a["path"]
    st = os.stat(p)
    res = {"path": p, "size": st.st_size, "mtime": int(st.st_mtime)}
    if kind_of(p) == "video":
        res.update(c_vinfo(rid, a))
    return res


def c_clip_image(rid, a):
    p = a["path"]
    if not have("wl-copy"):
        raise RuntimeError("wl-copy is not installed")
    mime = "image/png" if p.lower().endswith(".png") else ("image/jpeg" if p.lower().endswith((".jpg", ".jpeg")) else "")
    if mime:
        with open(p, "rb") as fh:
            subprocess.Popen(["wl-copy", "--type", mime], stdin=fh, stdout=subprocess.DEVNULL,
                             stderr=subprocess.DEVNULL)
    else:
        uri = "file://" + urllib.parse.quote(p) + "\r\n"
        subprocess.Popen(["wl-copy", "--type", "text/uri-list"], stdin=subprocess.PIPE, stdout=subprocess.DEVNULL,
                         stderr=subprocess.DEVNULL).communicate(uri.encode(), timeout=3)
    return {}
