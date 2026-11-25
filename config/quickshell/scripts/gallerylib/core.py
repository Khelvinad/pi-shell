import os
from qsbackend import HOME, run as _run

CONFIG_HOME = os.environ.get("XDG_CONFIG_HOME", os.path.join(HOME, ".config"))
CACHE = os.path.join(os.environ.get("XDG_CACHE_HOME", os.path.join(HOME, ".cache")), "qs-gallery")
THUMBS = os.path.join(CACHE, "thumbs")
INFO_CACHE = os.path.join(CACHE, "vinfo.json")
PREFS = os.path.join(CONFIG_HOME, "quickshell", "gallery-prefs.json")
IMAGE_EXT = set("png jpg jpeg gif webp bmp avif tif tiff heic heif jxl".split())
VIDEO_EXT = set("mp4 mkv webm avi mov m4v mpg mpeg 3gp wmv flv ts".split())
SKIP_DIRS = {"node_modules", "__pycache__", "venv", ".venv", "site-packages", "thumbnails", "Trash"}
MIN_IMAGE_BYTES = 3072
MAX_DEPTH = 8


def run(cmd, timeout=30):
    return _run(cmd, timeout)


def ext_of(name):
    i = name.rfind(".")
    return name[i + 1:].lower() if i > 0 else ""


def kind_of(name):
    e = ext_of(name)
    if e in IMAGE_EXT:
        return "image"
    if e in VIDEO_EXT:
        return "video"
    return ""


def unique(dirpath, name):
    p = os.path.join(dirpath, name)
    if not os.path.lexists(p):
        return p
    i = name.rfind(".")
    base, ext = (name[:i], name[i:]) if i > 0 else (name, "")
    n = 2
    while True:
        p = os.path.join(dirpath, "%s (%d)%s" % (base, n, ext))
        if not os.path.lexists(p):
            return p
        n += 1
