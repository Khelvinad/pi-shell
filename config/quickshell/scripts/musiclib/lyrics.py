import json
import os
import subprocess
import sys
import urllib.request
from musiclib.core import CACHE_DIR, DATA_DIR
from musiclib.importer import trash
from musiclib.library import refresh_track


def http_json(url):
    req = urllib.request.Request(url, headers={"User-Agent": "qs-music/1.0 (Quickshell music player)"})
    with urllib.request.urlopen(req, timeout=12) as r:
        return json.loads(r.read().decode("utf-8"))


def fetch_lyrics(artist, title, album, duration):
    base = "https://lrclib.net/api/"
    q = {"artist_name": artist or "", "track_name": title or ""}
    if album:
        q["album_name"] = album
    if duration:
        q["duration"] = str(int(round(float(duration))))
    res = None
    try:
        res = http_json(base + "get?" + urllib.parse.urlencode(q))
    except urllib.error.HTTPError as e:
        if e.code != 404:
            raise
    except Exception:
        res = None
    if not res or not (res.get("syncedLyrics") or res.get("plainLyrics")):
        lst = http_json(base + "search?" + urllib.parse.urlencode({"track_name": title or "", "artist_name": artist or ""}))
        if not lst:
            lst = http_json(base + "search?" + urllib.parse.urlencode({"q": ((artist or "") + " " + (title or "")).strip()}))
        best = None
        for it in lst or []:
            if it.get("syncedLyrics") or it.get("plainLyrics"):
                if duration and it.get("duration"):
                    if abs(float(it["duration"]) - float(duration)) > 8:
                        best = best or it
                        continue
                best = it
                break
        res = best
    if not res:
        return {"found": False}
    return {"found": True, "synced": res.get("syncedLyrics") or "", "plain": res.get("plainLyrics") or "",
            "title": res.get("trackName") or "", "artist": res.get("artistName") or ""}


def c_lyrics_fetch(rid, a):
    return fetch_lyrics(a.get("artist"), a.get("title"), a.get("album"), a.get("duration"))

TR_VENV = os.path.join(DATA_DIR, "tr-venv")
TR_CACHE = os.path.join(CACHE_DIR, "lyrics-tr")
TR_HELPER = os.path.join(os.path.dirname(os.path.abspath(__file__)), "lyrics_translate.py")


def tr_python():
    vp = os.path.join(TR_VENV, "bin", "python")
    if os.path.exists(vp):
        return vp
    try:
        __import__("deep_translator")
        return sys.executable
    except Exception:
        return ""


def c_lyrics_translate(rid, a):
    items = [[str(p or ""), str(c or "")] for p, c in (a.get("items") or [])]
    if not items:
        return {"tr": [], "engine": "cache"}
    py = tr_python()
    if not py:
        raise RuntimeError("deep_translator")
    req = {"items": items, "target": str(a.get("target") or "en"), "engine": str(a.get("engine") or "auto"),
           "state": CACHE_DIR, "linecache": TR_CACHE}
    r = subprocess.run([py, TR_HELPER], input=json.dumps(req), capture_output=True, text=True, timeout=120)
    try:
        res = json.loads(r.stdout.strip().splitlines()[-1])
    except Exception:
        raise RuntimeError((r.stderr or "translate failed").strip()[-300:])
    if not res.get("ok"):
        raise RuntimeError(res.get("error") or "translate failed")
    tr = res.get("tr") or []
    if len(tr) != len(items):
        raise RuntimeError("translate: line count mismatch")
    return {"tr": tr, "engine": res.get("engine", "")}


def c_lrc_save(rid, a):
    p = os.path.splitext(a["path"])[0] + ".lrc"
    txt = a.get("text") or ""
    if not txt.strip():
        if os.path.exists(p):
            trash(p)
        return ""
    with open(p, "w", encoding="utf-8") as f:
        f.write(txt)
    refresh_track(a["path"])
    return p
