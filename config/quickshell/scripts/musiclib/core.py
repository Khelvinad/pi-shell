import json
import os
import subprocess
import sys
import threading

HOME = os.path.expanduser("~")
DATA_DIR = os.path.join(os.environ.get("XDG_DATA_HOME") or os.path.join(HOME, ".local", "share"), "qs-music")
CACHE_DIR = os.path.join(os.environ.get("XDG_CACHE_HOME") or os.path.join(HOME, ".cache"), "qs-music")
COVER_DIR = os.path.join(CACHE_DIR, "covers")
LIB_CACHE = os.path.join(CACHE_DIR, "library.json")
PREFS_FILE = os.path.join(DATA_DIR, "prefs.json")
PLAYLISTS_FILE = os.path.join(DATA_DIR, "playlists.json")
STATE_FILE = os.path.join(DATA_DIR, "state.json")

for _d in (DATA_DIR, CACHE_DIR, COVER_DIR):
    os.makedirs(_d, exist_ok=True)

AUDIO_EXT = {".mp3", ".flac", ".m4a", ".mp4", ".aac", ".alac", ".ogg", ".oga", ".opus",
             ".wav", ".aif", ".aiff", ".wma", ".ape", ".wv", ".mpc"}

IMAGE_EXT = {".jpg", ".jpeg", ".png", ".webp", ".bmp"}
FOLDER_COVERS = ("cover", "folder", "front", "album", "albumart", "albumartsmall")


def music_dir():
    try:
        out = subprocess.run(["xdg-user-dir", "MUSIC"], capture_output=True, text=True, timeout=2).stdout.strip()
        if out and out != HOME:
            return out
    except Exception:
        pass
    for n in ("Music", "Música", "Musica"):
        p = os.path.join(HOME, n)
        if os.path.isdir(p):
            return p
    return os.path.join(HOME, "Music")

_out_lock = threading.Lock()


def emit(obj):
    s = json.dumps(obj, ensure_ascii=False, separators=(",", ":"))
    with _out_lock:
        sys.stdout.write(s + "\n")
        sys.stdout.flush()


def log(*a):
    print("[music_backend]", *a, file=sys.stderr, flush=True)


def read_json(path, default):
    try:
        with open(path, "r", encoding="utf-8") as f:
            return json.load(f)
    except Exception:
        return default


def write_json(path, data):
    tmp = path + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False)
    os.replace(tmp, path)


def mime_ext(mime, data=b""):
    m = (mime or "").lower()
    if "png" in m or data[:8] == b"\x89PNG\r\n\x1a\n":
        return ".png"
    if "webp" in m or (data[:4] == b"RIFF" and data[8:12] == b"WEBP"):
        return ".webp"
    return ".jpg"


def sniff_mime(data):
    if data[:8] == b"\x89PNG\r\n\x1a\n":
        return "image/png"
    if data[:4] == b"RIFF" and data[8:12] == b"WEBP":
        return "image/webp"
    return "image/jpeg"

_ASYNC = object()
