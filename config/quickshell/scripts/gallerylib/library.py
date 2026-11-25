import os
import json
import time
from qsbackend import HOME, emit, have
from gallerylib.core import CONFIG_HOME, MAX_DEPTH, MIN_IMAGE_BYTES, PREFS, SKIP_DIRS, kind_of, run


def xdg_dirs():
    res = {}
    try:
        with open(os.path.join(CONFIG_HOME, "user-dirs.dirs")) as fh:
            for line in fh:
                line = line.strip()
                if not line.startswith("XDG_") or "=" not in line:
                    continue
                k, v = line.split("=", 1)
                v = os.path.normpath(os.path.expanduser(v.strip().strip('"').replace("$HOME", HOME)))
                if v != os.path.normpath(HOME):
                    res[k[4:-4].lower()] = v
    except OSError:
        pass
    fallback = {"pictures": ("Pictures", "Imágenes", "Imagenes"), "videos": ("Videos", "Vídeos"),
                "download": ("Downloads", "Descargas"), "desktop": ("Desktop", "Escritorio"),
                "documents": ("Documents", "Documentos")}
    for key, names in fallback.items():
        if key in res and os.path.isdir(res[key]):
            continue
        for n in names:
            p = os.path.join(HOME, n)
            if os.path.isdir(p):
                res[key] = p
                break
    return res


def load_prefs():
    try:
        with open(PREFS) as fh:
            d = json.load(fh)
            return d if isinstance(d, dict) else {}
    except (OSError, ValueError):
        return {}


def save_prefs(d):
    os.makedirs(os.path.dirname(PREFS), exist_ok=True)
    tmp = PREFS + ".tmp"
    with open(tmp, "w") as fh:
        json.dump(d, fh, ensure_ascii=False, indent=1)
    os.replace(tmp, PREFS)


def xdg_user_dir(name, fallback):
    p = ""
    if have("xdg-user-dir"):
        code, so, _ = run(["xdg-user-dir", name], 3)
        if code == 0:
            p = so.strip()
    if not p or not os.path.isdir(p):
        p = os.path.join(HOME, fallback)
    return p


def special_dirs():
    pics = xdg_user_dir("PICTURES", "Pictures")
    vids = xdg_user_dir("VIDEOS", "Videos")
    cand = {
        "screenshots": [os.path.join(pics, "Screenshots"), os.path.join(HOME, "Screenshots"),
                        os.path.join(HOME, "Pictures", "Screenshots")],
        "recordings": [os.path.join(vids, "Recordings"), os.path.join(HOME, "Recordings"),
                       os.path.join(HOME, "Videos", "Recordings")],
        "wallpapers": [os.path.join(HOME, "Wallpapers")],
    }
    res = {}
    for k, ps in cand.items():
        for p in ps:
            if os.path.isdir(p):
                res[k] = os.path.normpath(p)
                break
    return res


def roots():
    x = xdg_dirs()
    out = []
    for k in ("pictures", "videos", "download", "desktop", "documents"):
        p = x.get(k)
        if p and os.path.isdir(p):
            out.append(p)
    out.extend(special_dirs().values())
    for p in load_prefs().get("extraRoots", []):
        p = os.path.normpath(os.path.expanduser(p))
        if os.path.isdir(p):
            out.append(p)
    res = []
    for p in sorted(set(out), key=len):
        rp = os.path.realpath(p)
        if not any(rp == os.path.realpath(r) or rp.startswith(os.path.realpath(r) + "/") for r in res):
            res.append(p)
    return res


def _media_item(de, d, depth, stack):
    name = de.name
    if name.startswith("."):
        return None
    try:
        if de.is_dir(follow_symlinks=False):
            if depth < MAX_DEPTH and name not in SKIP_DIRS:
                stack.append((de.path, depth + 1))
            return None
        k = kind_of(name)
        st = de.stat() if k else None
    except OSError:
        return None
    if not k or (k == "image" and st.st_size < MIN_IMAGE_BYTES):
        return None
    return (st.st_dev, st.st_ino), {"p": de.path, "n": name, "k": k, "m": int(st.st_mtime), "s": st.st_size,
                                    "d": d, "a": os.path.basename(d) or d}


def _scan_root(root, seen, flush):
    stack, total = [(root, 0)], 0
    while stack:
        d, depth = stack.pop()
        try:
            it = os.scandir(d)
        except OSError:
            continue
        with it:
            for de in it:
                got = _media_item(de, d, depth, stack)
                if got and got[0] not in seen:
                    seen.add(got[0])
                    flush.add(got[1])
                    total += 1
        flush.maybe()
    return total


class _Batcher:
    def __init__(self, rid):
        self.rid, self.items, self.last = rid, [], time.time()

    def add(self, it):
        self.items.append(it)

    def maybe(self, force=False):
        if self.items and (force or len(self.items) >= 400 or time.time() - self.last > 0.2):
            emit({"event": "scan", "id": self.rid, "items": self.items})
            self.items, self.last = [], time.time()


def c_scan(rid, a):
    rs, seen, flush = roots(), set(), _Batcher(rid)
    total = sum(_scan_root(root, seen, flush) for root in rs)
    flush.maybe(force=True)
    x = xdg_dirs()
    return {"count": total, "roots": rs, "pictures": x.get("pictures", ""), "videos": x.get("videos", ""),
            "special": special_dirs(), "tools": {k: have(k) for k in ("ffmpeg", "ffprobe", "wl-copy")}}


def c_prefs_load(rid, a):
    return load_prefs()


def c_prefs_save(rid, a):
    d = load_prefs()
    d.update(a.get("prefs") or {})
    save_prefs(d)
    return {}
