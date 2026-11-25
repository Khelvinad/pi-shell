import json
import os
import shutil
import subprocess
import sys
import threading
import time
from musiclib.core import AUDIO_EXT, _ASYNC, emit, log, music_dir
from musiclib.library import load_prefs, refresh_track

_SEARCH_PY = r"""
import sys, json
from spotdl.utils.config import DEFAULT_CONFIG
from spotdl.utils.spotify import SpotifyClient
SpotifyClient.init(client_id=DEFAULT_CONFIG["client_id"], client_secret=DEFAULT_CONFIG["client_secret"],
                   user_auth=False, no_cache=True, headless=True)
q, n = sys.argv[1], int(sys.argv[2])
raw = SpotifyClient().search(q, "track", n) if n else SpotifyClient().search(q)
out = []
for t in ((raw or {}).get("tracks") or {}).get("items") or []:
    if not t:
        continue
    al = t.get("album") or {}
    imgs = al.get("images") or []
    out.append({
        "id": t.get("id") or "",
        "title": t.get("name") or "",
        "artists": [a.get("name") or "" for a in (t.get("artists") or [])],
        "album": al.get("name") or "",
        "year": (al.get("release_date") or "")[:4],
        "dur": (t.get("duration_ms") or 0) / 1000.0,
        "cover": (imgs[1] if len(imgs) > 1 else imgs[0])["url"] if imgs else "",
        "url": ((t.get("external_urls") or {}).get("spotify")) or ("https://open.spotify.com/track/" + str(t.get("id"))),
        "explicit": bool(t.get("explicit")),
    })
print("@@RESULT@@" + json.dumps(out))
"""

_dl_jobs = {}
_dl_sem = threading.Semaphore(2)


def spotdl_bin():
    cands = [load_prefs().get("spotdlPath") or "", shutil.which("spotdl") or "",
             os.path.expanduser("~/.local/bin/spotdl"), os.path.expanduser("~/.local/share/pipx/venvs/spotdl/bin/spotdl")]
    for c in cands:
        if c and os.path.isfile(c) and os.access(c, os.X_OK):
            return c
    return ""


def spotdl_python(binp):
    try:
        with open(binp, "rb") as f:
            first = f.readline().decode("utf-8", "replace").strip()
        if first.startswith("#!"):
            parts = first[2:].split()
            if parts and "python" in os.path.basename(parts[-1] if parts[0].endswith("env") else parts[0]):
                exe = parts[-1] if parts[0].endswith("env") else parts[0]
                return shutil.which(exe) or exe
    except Exception:
        pass
    return sys.executable


def c_online_status(rid, a):
    b = spotdl_bin()
    return {"available": bool(b), "path": b, "ffmpeg": bool(shutil.which("ffmpeg"))}


def c_online_search(rid, a):
    q = (a.get("query") or "").strip()
    if not q:
        return []
    b = spotdl_bin()
    if not b:
        raise RuntimeError("spotdl is not installed (or set its path in the preferences)")
    py = spotdl_python(b)
    try:
        r = subprocess.run([py, "-c", _SEARCH_PY, q, str(int(a.get("limit") or 15))],
                           capture_output=True, text=True, timeout=45)
    except subprocess.TimeoutExpired:
        raise RuntimeError("the search took too long")
    for line in (r.stdout or "").splitlines()[::-1]:
        if line.startswith("@@RESULT@@"):
            return json.loads(line[10:])
    err = (r.stderr or "").strip().splitlines()
    raise RuntimeError(err[-1] if err else "couldn't search online")


def _audio_snapshot(d):
    out = {}
    for root, _, files in os.walk(d):
        for fn in files:
            if os.path.splitext(fn)[1].lower() in AUDIO_EXT:
                fp = os.path.join(root, fn)
                try:
                    out[fp] = os.stat(fp).st_mtime
                except OSError:
                    pass
    return out

FAIL_KEYS = ("error", "exception", "no results", "unable", "failed", "could not", "lookup", "not found", "forbidden", "sign in")


def _spotdl_cmd(b, a, dest):
    fmt = a.get("fmt") if a.get("fmt") in ("mp3", "flac", "ogg", "opus", "m4a", "wav") else "mp3"
    cmd = [b, "download", a.get("url") or a.get("query") or "", "--output",
           os.path.join(dest, "{artists} - {title}.{output-ext}"), "--format", fmt, "--print-errors", "--simple-tui"]
    if a.get("synced", True):
        cmd += ["--generate-lrc", "--lyrics", "synced", "genius"]
    return cmd


def _run_spotdl(rid, cmd, dest):
    env = dict(os.environ, NO_COLOR="1", TERM="dumb", PYTHONUNBUFFERED="1")
    proc = subprocess.Popen(cmd, cwd=dest, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                            text=True, env=env, bufsize=1)
    _dl_jobs[rid] = proc
    lines = []
    for line in proc.stdout:
        line = line.strip()
        if line:
            lines.append(line)
            emit({"event": "dl", "id": rid, "line": line[:300]})
    return proc.wait(), lines


def _failure(code, lines, new):
    bad = [l for l in lines if any(k in l.lower() for k in FAIL_KEYS)]
    msg = (bad or lines[-12:] or ["spotdl failed (code %s)" % code])[-1]
    if code == 0 and not new:
        msg = "spotdl didn't save any file: " + msg + " (try updating: pip install -U spotdl yt-dlp)"
    return RuntimeError(msg[:260])


def _download(rid, a):
    b = spotdl_bin()
    if not b:
        raise RuntimeError("spotdl is not installed")
    dest = (load_prefs().get("libDirs") or [music_dir()])[0]
    os.makedirs(dest, exist_ok=True)
    before, t0 = _audio_snapshot(dest), time.time()
    code, lines = _run_spotdl(rid, _spotdl_cmd(b, a, dest), dest)
    if code != 0 and rid not in _dl_jobs:
        raise RuntimeError("cancelled")
    new = [p for p, mt in _audio_snapshot(dest).items() if p not in before or mt >= t0 - 1]
    alltxt = "\n".join(lines).lower()
    if code == 0 and not new and ("already exists" in alltxt or "skipping" in alltxt):
        return {"paths": [], "tracks": [], "exists": True}
    if code != 0 or not new:
        raise _failure(code, lines, new)
    tracks = []
    for p in new:
        try:
            tracks.append(refresh_track(p))
        except Exception as e:
            log("refresh", p, e)
    return {"paths": new, "tracks": tracks}


def _run_download(rid, a):
    with _dl_sem:
        try:
            emit({"id": rid, "ok": True, "data": _download(rid, a)})
        except Exception as e:
            emit({"id": rid, "ok": False, "error": str(e) or type(e).__name__})
        finally:
            _dl_jobs.pop(rid, None)


def c_online_download(rid, a):
    threading.Thread(target=_run_download, args=(rid, a), daemon=True).start()
    return _ASYNC


def c_online_cancel(rid, a):
    p = _dl_jobs.pop(a.get("target"), None)
    if p:
        try:
            p.terminate()
        except Exception:
            pass
    return True
