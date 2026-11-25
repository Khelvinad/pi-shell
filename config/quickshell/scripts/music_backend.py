#!/usr/bin/env python3
"""Music player backend (MusicPlayer.qml), line-delimited JSON over stdin/stdout."""
import json
import os
import shutil
import sys
import traceback
from concurrent.futures import ThreadPoolExecutor
try:
    import mutagen
    from mutagen import File as MFile
    HAVE_MUTAGEN = True
except Exception:
    mutagen = None
    MFile = None
    HAVE_MUTAGEN = False
from musiclib.commands import c_cover_extract, c_expand, c_export_m3u, c_import, c_lib_dirs, c_open_external, c_pick, c_playlist_cover, c_playlists_save, c_prefs_save, c_read_m3u, c_read_text, c_remove, c_scan, c_state_save, c_tags_write, c_track_get
from musiclib.core import DATA_DIR, HOME, STATE_FILE, _ASYNC, emit, log, music_dir, read_json
from musiclib import library
from musiclib.library import load_playlists, load_prefs, save_lib
from musiclib.lyrics import c_lrc_save, c_lyrics_fetch, c_lyrics_translate
from musiclib.mpris import Mpris
from musiclib.online import c_online_cancel, c_online_download, c_online_search, c_online_status


MPRIS = None


def c_init(rid, a):
    prefs = load_prefs()
    pickers = [p for p in ("zenity", "kdialog", "yad") if shutil.which(p)]
    return {"home": HOME, "musicDir": music_dir(), "dataDir": DATA_DIR, "prefs": prefs,
            "playlists": load_playlists(), "state": read_json(STATE_FILE, {}),
            "mutagen": HAVE_MUTAGEN, "picker": pickers[0] if pickers else "",
            "mpris": bool(MPRIS and MPRIS.ok)}


def c_mpris(rid, a):
    if MPRIS:
        MPRIS.update(dict(a))
    return None

COMMANDS = {
    "init": c_init, "scan": c_scan, "track_get": c_track_get, "tags_write": c_tags_write,
    "cover_extract": c_cover_extract, "import": c_import, "pick": c_pick, "read_text": c_read_text,
    "lyrics_fetch": c_lyrics_fetch, "lyrics_translate": c_lyrics_translate, "lrc_save": c_lrc_save, "remove": c_remove,
    "prefs_save": c_prefs_save, "state_save": c_state_save, "playlists_save": c_playlists_save,
    "playlist_cover": c_playlist_cover, "export_m3u": c_export_m3u, "read_m3u": c_read_m3u,
    "online_status": c_online_status, "online_search": c_online_search,
    "online_download": c_online_download, "online_cancel": c_online_cancel,
    "lib_dirs": c_lib_dirs, "mpris": c_mpris, "expand": c_expand, "open_external": c_open_external,
}

INLINE = {"mpris", "prefs_save", "state_save", "playlists_save"}


def handle(req):
    rid = req.get("id")
    cmd = req.get("cmd")
    fn = COMMANDS.get(cmd)
    if fn is None:
        emit({"id": rid, "ok": False, "error": "comando desconocido: %s" % cmd})
        return
    try:
        data = fn(rid, req.get("args") or {})
        if cmd != "mpris" and data is not _ASYNC:
            emit({"id": rid, "ok": True, "data": data})
    except Exception as e:
        log(cmd, "→", "".join(traceback.format_exception_only(type(e), e)).strip())
        emit({"id": rid, "ok": False, "error": str(e) or type(e).__name__})


def main():
    global MPRIS
    if os.environ.get("QS_MUSIC_NO_MPRIS") != "1":
        MPRIS = Mpris()
    pool = ThreadPoolExecutor(max_workers=4)
    for line in sys.stdin:
        line = line.strip()
        if not line:
            continue
        try:
            req = json.loads(line)
        except Exception:
            continue
        if req.get("cmd") in INLINE:
            handle(req)
        else:
            pool.submit(handle, req)
    pool.shutdown(wait=False, cancel_futures=True)
    if library._lib_dirty:
        save_lib()

if __name__ == "__main__":
    main()
