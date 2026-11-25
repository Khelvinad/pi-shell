import os
import stat
from qsbackend import HOME

CONFIG_HOME = os.environ.get("XDG_CONFIG_HOME", os.path.join(HOME, ".config"))
CACHE = os.path.join(os.environ.get("XDG_CACHE_HOME", os.path.join(HOME, ".cache")), "qs-fm")
THUMBS = os.path.join(CACHE, "thumbs")
PREFS = os.path.join(CONFIG_HOME, "quickshell", "fm-prefs.json")
EXT = {
    "image": "png jpg jpeg gif webp bmp svg avif tif tiff heic heif ico jxl",
    "video": "mp4 mkv webm avi mov flv wmv m4v mpg mpeg ts 3gp",
    "audio": "mp3 flac ogg oga wav m4a aac opus wma aiff",
    "archive": "zip tar gz tgz xz txz bz2 tbz2 tbz zst 7z rar iso lz lzma cab deb rpm",
    "pdf": "pdf",
    "doc": "doc docx odt rtf txt md epub xls xlsx ods ppt pptx odp csv tex log",
    "code": "py js ts jsx tsx qml c cc cpp h hpp rs go java kt sh bash zsh fish lua json toml yaml yml "
            "html htm css scss xml conf ini cfg rb php sql vim nix mk cmake desktop service",
}

EXTMAP = {}

for _cat, _exts in EXT.items():
    for _e in _exts.split():
        EXTMAP[_e] = _cat

ARCHIVE_SUFFIXES = (".tar.gz", ".tar.xz", ".tar.bz2", ".tar.zst", ".tar.lz", ".tar")


def ext_of(name):
    low = name.lower()
    for s in ARCHIVE_SUFFIXES:
        if low.endswith(s) and len(low) > len(s):
            return s[1:]
    i = low.rfind(".")
    return low[i + 1:] if i > 0 else ""


def category(name, is_dir, mode):
    if is_dir:
        return "dir"
    e = ext_of(name)
    if e.startswith("tar"):
        return "archive"
    c = EXTMAP.get(e)
    if c:
        return c
    if mode & 0o111:
        return "exec"
    return "file"


def count_children(path):
    try:
        n = 0
        with os.scandir(path) as it:
            for _ in it:
                n += 1
                if n >= 9999:
                    break
        return n
    except OSError:
        return -1


def entry(path, name=None, count=False):
    name = name or os.path.basename(path.rstrip("/")) or path
    try:
        lst = os.lstat(path)
    except OSError:
        return None
    link = stat.S_ISLNK(lst.st_mode)
    st = lst
    broken = False
    if link:
        try:
            st = os.stat(path)
        except OSError:
            broken = True
    d = stat.S_ISDIR(st.st_mode)
    e = {
        "n": name,
        "p": path,
        "d": d,
        "l": link,
        "b": broken,
        "s": 0 if d else st.st_size,
        "m": int(st.st_mtime),
        "perm": stat.filemode(st.st_mode)[1:],
        "h": name.startswith("."),
        "c": category(name, d, st.st_mode),
        "e": "" if d else ext_of(name),
    }
    if d and count:
        e["k"] = count_children(path)
    return e


def fs_usage(path):
    try:
        v = os.statvfs(path)
        return v.f_bavail * v.f_frsize, v.f_blocks * v.f_frsize
    except OSError:
        return -1, -1


def unique(dirpath, name):
    p = os.path.join(dirpath, name)
    if not os.path.lexists(p):
        return p
    e = ext_of(name)
    if e and not name.startswith(".") and name.lower().endswith("." + e):
        base, ext = name[: -(len(e) + 1)], "." + name[-len(e):]
    else:
        base, ext = name, ""
    i = 2
    while True:
        p = os.path.join(dirpath, "%s (%d)%s" % (base, i, ext))
        if not os.path.lexists(p):
            return p
        i += 1


def inside(child, parent):
    child = os.path.realpath(child)
    parent = os.path.realpath(parent)
    return child == parent or child.startswith(parent.rstrip("/") + "/")


def has_subdirs(path):
    try:
        with os.scandir(path) as it:
            for de in it:
                try:
                    if de.is_dir() and not de.name.startswith("."):
                        return True
                except OSError:
                    pass
    except OSError:
        pass
    return False
