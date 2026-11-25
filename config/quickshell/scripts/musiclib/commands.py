import os
import subprocess
import urllib.request
try:
    import mutagen
    from mutagen import File as MFile
    HAVE_MUTAGEN = True
except Exception:  # pragma: no cover
    mutagen = None
    MFile = None
    HAVE_MUTAGEN = False
from musiclib.core import AUDIO_EXT, PLAYLISTS_FILE, STATE_FILE, emit, log, mime_ext, music_dir, write_json
from musiclib.covers import cache_cover, folder_cover, read_image
from musiclib.importer import do_import, pick, trash
from musiclib.library import _lib, _lib_lock, load_prefs, refresh_track, save_lib, save_prefs, scan, sidecar_lrc, walk_audio
from musiclib.tags_read import FIELDS, read_tags
from musiclib.tags_write import write_tags


def c_scan(rid, a):
    return scan(rid, bool(a.get("force")))


def c_track_get(rid, a):
    p = a["path"]
    tags, cover, cmime, dur = read_tags(p, want_cover=True, want_lyrics=True)
    art = cache_cover(cover, cmime) if cover else ""
    lrc = sidecar_lrc(p)
    lrc_text = ""
    if lrc:
        try:
            with open(lrc, "r", encoding="utf-8", errors="replace") as f:
                lrc_text = f.read()
        except Exception:
            pass
    st = os.stat(p)
    return {"path": p, "tags": tags, "art": art, "embeddedArt": bool(cover), "folderArt": folder_cover(p),
            "duration": dur, "lrc": lrc, "lrcText": lrc_text, "size": st.st_size,
            "writable": os.access(p, os.W_OK), "format": os.path.splitext(p)[1][1:].upper(),
            "bitrate": _bitrate(p)}


def _bitrate(p):
    if not HAVE_MUTAGEN:
        return 0
    try:
        f = MFile(p)
        return int(getattr(f.info, "bitrate", 0) or 0) // 1000
    except Exception:
        return 0


def c_tags_write(rid, a):
    paths = a.get("paths") or [a["path"]]
    changes = {k: str(v) for k, v in (a.get("tags") or {}).items() if k in FIELDS}
    per = a.get("perTrack") or {}
    cover = a.get("cover") or {}
    mode = cover.get("mode", "keep")
    cdata = None
    if mode == "set":
        cdata, _m = read_image(cover["file"])
    lyrics_lrc = a.get("lrcSidecar")
    out, errors = [], []
    for i, p in enumerate(paths):
        if len(paths) > 1:
            emit({"event": "write", "id": rid, "done": i, "total": len(paths), "cur": os.path.basename(p)})
        try:
            ch = dict(changes)
            ch.update({k: str(v) for k, v in (per.get(p) or {}).items() if k in FIELDS})
            write_tags(p, ch, mode, cover_data=cdata)
            if lyrics_lrc == "delete":
                s = sidecar_lrc(p)
                if s:
                    try:
                        trash(s)
                    except Exception:
                        pass
            out.append(refresh_track(p))
        except Exception as e:
            errors.append(os.path.basename(p) + ": " + str(e))
    save_lib()
    if errors and not out:
        raise RuntimeError("; ".join(errors[:3]))
    return {"tracks": out, "errors": errors}


def c_cover_extract(rid, a):
    p = a["path"]
    _t, cover, cmime, _d = read_tags(p, want_cover=True, want_lyrics=False)
    if not cover:
        raise ValueError("it has no cover")
    dst = os.path.join(os.path.dirname(p), "cover" + mime_ext(cmime, cover))
    with open(dst, "wb") as f:
        f.write(cover)
    return dst


def c_import(rid, a):
    return do_import(rid, a.get("paths") or [], a.get("mode") or "copy")


def c_pick(rid, a):
    return pick(a.get("title") or "Music", a.get("kind") or "audio")


def c_read_text(rid, a):
    with open(a["path"], "r", encoding="utf-8", errors="replace") as f:
        return f.read(2 * 1024 * 1024)


def c_remove(rid, a):
    prefs = load_prefs()
    excluded = set(prefs.get("excluded") or [])
    extra = list(prefs.get("extraFiles") or [])
    done = []
    for p in a.get("paths") or []:
        try:
            if a.get("trash"):
                trash(p)
                lrc = sidecar_lrc(p)
                if lrc:
                    trash(lrc)
            else:
                if p in extra:
                    extra.remove(p)
                else:
                    excluded.add(p)
            with _lib_lock:
                _lib.pop(p, None)
            done.append(p)
        except Exception as e:
            log("couldn't remove", p, e)
    save_prefs({"excluded": sorted(excluded), "extraFiles": extra})
    save_lib()
    return done


def c_prefs_save(rid, a):
    save_prefs(a.get("prefs") or {})
    return True


def c_state_save(rid, a):
    write_json(STATE_FILE, a.get("state") or {})
    return True


def c_playlists_save(rid, a):
    write_json(PLAYLISTS_FILE, a.get("playlists") or [])
    return True


def c_playlist_cover(rid, a):
    data, mime = read_image(a["file"])
    return cache_cover(data, mime)


def c_export_m3u(rid, a):
    dst = a["dest"]
    with open(dst, "w", encoding="utf-8") as f:
        f.write("#EXTM3U\n")
        for p in a.get("paths") or []:
            tr = _lib.get(p) or {}
            f.write("#EXTINF:%d,%s - %s\n%s\n" % (int(tr.get("dur") or 0), tr.get("ar", ""), tr.get("t", ""), p))
    return dst


def c_read_m3u(rid, a):
    base = os.path.dirname(a["path"])
    out = []
    with open(a["path"], "r", encoding="utf-8", errors="replace") as f:
        for l in f:
            l = l.strip()
            if not l or l.startswith("#"):
                continue
            if l.startswith("file://"):
                l = urllib.parse.unquote(l[7:])
            p = l if os.path.isabs(l) else os.path.normpath(os.path.join(base, l))
            if os.path.isfile(p):
                out.append(p)
    return out


def c_lib_dirs(rid, a):
    dirs = [os.path.expanduser(d) for d in (a.get("dirs") or []) if d]
    save_prefs({"libDirs": dirs or [music_dir()]})
    return load_prefs()["libDirs"]


def c_expand(rid, a):
    import re
    def nat(p):
        return [int(x) if x.isdigit() else x.lower() for x in re.split(r"(\d+)", p)]
    out = []
    for p in a.get("paths") or []:
        p = os.path.expanduser(p)
        if os.path.isdir(p):
            out.extend(sorted(walk_audio([p]), key=nat))
        elif os.path.isfile(p) and os.path.splitext(p)[1].lower() in AUDIO_EXT:
            out.append(p)
    return out


def c_open_external(rid, a):
    subprocess.Popen(["xdg-open", a["path"]], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                     start_new_session=True)
    return True
