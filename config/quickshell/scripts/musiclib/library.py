import os
import threading
import time
from musiclib.core import AUDIO_EXT, LIB_CACHE, PLAYLISTS_FILE, PREFS_FILE, emit, log, music_dir, read_json, write_json
from musiclib.covers import cache_cover, folder_cover
from musiclib.tags_read import read_tags
from musiclib.tags_write import _int

_lib_lock = threading.Lock()
_lib = read_json(LIB_CACHE, {})

if not isinstance(_lib, dict):
    _lib = {}

_lib_dirty = False
_scan_lock = threading.Lock()


def sidecar_lrc(path):
    base = os.path.splitext(path)[0]
    for ext in (".lrc", ".LRC"):
        if os.path.isfile(base + ext):
            return base + ext
    return ""


def make_track(path, st=None):
    st = st or os.stat(path)
    tags, cover, cmime, dur = read_tags(path, want_cover=True, want_lyrics=True)
    art = cache_cover(cover, cmime) if cover else ""
    if not art:
        art = folder_cover(path)
    stem = os.path.splitext(os.path.basename(path))[0]
    title = tags["title"] or stem
    artist = tags["artist"]
    if not tags["title"] and not artist and " - " in stem:
        a, b = stem.split(" - ", 1)
        artist, title = a.strip(), b.strip()
    lrc = sidecar_lrc(path)
    return {
        "p": path,
        "t": title,
        "ar": artist,
        "al": tags["album"],
        "aa": tags["albumartist"],
        "n": _int(tags["track"]),
        "dn": _int(tags["disc"]),
        "y": tags["year"][:4] if tags["year"] else "",
        "g": tags["genre"],
        "dur": round(dur, 2),
        "art": art,
        "lyr": bool(tags["lyrics"].strip()) or bool(lrc),
        "ext": os.path.splitext(path)[1][1:].lower(),
        "mt": int(st.st_mtime),
        "sz": st.st_size,
        "add": int(_lib.get(path, {}).get("add") or time.time()),
    }


def save_lib():
    global _lib_dirty
    with _lib_lock:
        data = dict(_lib)
        _lib_dirty = False
    try:
        write_json(LIB_CACHE, data)
    except Exception as e:
        log("couldn't save the cache", e)


def walk_audio(roots):
    seen = set()
    for r in roots:
        r = os.path.expanduser(r)
        if os.path.isfile(r):
            if os.path.splitext(r)[1].lower() in AUDIO_EXT and r not in seen:
                seen.add(r)
                yield r
            continue
        if not os.path.isdir(r):
            continue
        for dp, dns, fns in os.walk(r, followlinks=True):
            dns[:] = [d for d in dns if not d.startswith(".")]
            for n in fns:
                if n.startswith("."):
                    continue
                if os.path.splitext(n)[1].lower() in AUDIO_EXT:
                    p = os.path.join(dp, n)
                    if p not in seen:
                        seen.add(p)
                        yield p


def lib_roots(prefs=None):
    prefs = prefs or load_prefs()
    roots = list(prefs.get("libDirs") or [music_dir()])
    roots += [p for p in (prefs.get("extraFiles") or []) if os.path.exists(p)]
    return roots


def _cached_or_new(p, st, force):
    cached = _lib.get(p)
    if cached and not force and cached.get("mt") == int(st.st_mtime) and cached.get("sz") == st.st_size \
            and (not cached.get("art") or os.path.exists(cached["art"])):
        if sidecar_lrc(p) and not cached.get("lyr"):
            return dict(cached, lyr=True), False
        return cached, False
    return make_track(p, st), True


def _forget_missing(keep):
    with _lib_lock:
        gone = [k for k in _lib if k not in keep]
        for k in gone:
            del _lib[k]
    return bool(gone)


def scan(rid, force=False):
    global _lib_dirty
    with _scan_lock:
        prefs = load_prefs()
        excluded = set(prefs.get("excluded") or [])
        paths = [p for p in walk_audio(lib_roots(prefs)) if p not in excluded]
        out, last, changed = [], 0.0, False
        for i, p in enumerate(paths):
            try:
                tr, new = _cached_or_new(p, os.stat(p), force)
            except OSError:
                continue
            except Exception as e:
                log("error with", p, e)
                continue
            changed = changed or new
            with _lib_lock:
                _lib[p] = tr
            out.append(tr)
            if time.time() - last > 0.25:
                last = time.time()
                emit({"event": "scan", "id": rid, "done": i + 1, "total": len(paths)})
        changed = _forget_missing(set(paths)) or changed
        with _lib_lock:
            _lib_dirty = _lib_dirty or changed
        if changed:
            save_lib()
        return out


def refresh_track(path):
    global _lib_dirty
    tr = make_track(path)
    with _lib_lock:
        _lib[path] = tr
        _lib_dirty = True
    return tr

DEFAULT_PREFS = {
    "libDirs": None, "extraFiles": [], "excluded": [], "volume": 0.8, "muted": False,
    "shuffle": False, "repeat": "off", "view": "songs", "sortKey": "title", "sortAsc": True,
    "importMode": "copy", "spotdlPath": "", "dlFormat": "mp3", "dlSynced": True, "sideW": 236, "panelOpen": True, "panelTab": "lyrics",
}


def load_prefs():
    p = dict(DEFAULT_PREFS)
    p.update(read_json(PREFS_FILE, {}) or {})
    if not p.get("libDirs"):
        p["libDirs"] = [music_dir()]
    return p


def save_prefs(new):
    p = load_prefs()
    p.update(new or {})
    write_json(PREFS_FILE, p)
    return p


def load_playlists():
    d = read_json(PLAYLISTS_FILE, [])
    return d if isinstance(d, list) else []
