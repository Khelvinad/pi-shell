import os
import json
import urllib.parse
from qsbackend import HOME, TRASH, have, run
from fmlib.core import CONFIG_HOME, entry, fs_usage, has_subdirs
from fmlib import devices as gdev


def c_list(rid, a):
    path = os.path.abspath(os.path.expanduser(a.get("path") or HOME))
    dirs_only = a.get("dirsOnly", False)
    items = []
    with os.scandir(path) as it:
        des = list(it)
    ndirs = 0
    for de in des:
        try:
            if de.is_dir():
                ndirs += 1
        except OSError:
            pass
    # phones / cameras / network over gvfs-fuse: every extra stat is a round trip, skip child counts
    count = ndirs <= 400 and not dirs_only and not gdev.is_remote(path)
    for de in des:
        if dirs_only:
            try:
                if not de.is_dir():
                    continue
            except OSError:
                continue
        e = entry(de.path, de.name, count)
        if e:
            if dirs_only:
                e["sub"] = has_subdirs(de.path)
            items.append(e)
    free, total = fs_usage(path)
    return {"path": path, "items": items, "free": free, "total": total,
            "writable": os.access(path, os.W_OK), "remote": gdev.is_remote(path)}


def xdg_dirs():
    res = {}
    f = os.path.join(CONFIG_HOME, "user-dirs.dirs")
    try:
        with open(f) as fh:
            for line in fh:
                line = line.strip()
                if not line.startswith("XDG_") or "=" not in line:
                    continue
                k, v = line.split("=", 1)
                v = v.strip().strip('"').replace("$HOME", HOME)
                v = os.path.normpath(os.path.expanduser(v))
                if v != os.path.normpath(HOME):
                    res[k[4:-4].lower()] = v
    except OSError:
        pass
    fallback = {"desktop": ("Desktop", "Escritorio"), "documents": ("Documents", "Documentos"),
                "download": ("Downloads", "Descargas"), "pictures": ("Pictures", "Imágenes", "Imagenes"),
                "music": ("Music", "Música", "Musica"), "videos": ("Videos", "Vídeos")}
    for key, names in fallback.items():
        if key in res and os.path.isdir(res[key]):
            continue
        for n in names:
            p = os.path.join(HOME, n)
            if os.path.isdir(p):
                res[key] = p
                break
    return res


def gtk_bookmarks():
    out = []
    for f in (os.path.join(CONFIG_HOME, "gtk-3.0", "bookmarks"), os.path.join(CONFIG_HOME, "gtk-4.0", "bookmarks")):
        try:
            with open(f) as fh:
                for line in fh:
                    line = line.strip()
                    if not line.startswith("file://"):
                        continue
                    parts = line.split(" ", 1)
                    p = urllib.parse.unquote(urllib.parse.urlparse(parts[0]).path)
                    label = parts[1] if len(parts) > 1 else os.path.basename(p.rstrip("/"))
                    if os.path.isdir(p) and p not in [b["p"] for b in out]:
                        out.append({"n": label, "p": p})
        except OSError:
            pass
    return out


def _listed(n, mp, fst):
    if not fst or fst in ("swap", "crypto_LUKS", "LVM2_member") or n.get("type") == "loop":
        return False
    if mp and (mp.startswith("/boot") or mp.startswith("/efi") or mp == "[SWAP]"):
        return False
    return not (fst == "vfat" and not mp and not (n.get("rm") or n.get("hotplug")))


def _block_entry(n, mp, fst, model):
    label = n.get("label") or (("Sistema" if mp == "/" else os.path.basename(mp)) if mp else "") \
        or (model.strip() if model else "") or os.path.basename(n.get("path", ""))
    e = {"n": label, "dev": n.get("path"), "p": mp or "", "fs": fst,
         "size": int(n.get("size") or 0), "rm": bool(n.get("rm") or n.get("hotplug"))}
    if mp:
        e["free"], e["total"] = fs_usage(mp)
    return e


def _walk_blocks(nodes, out, model=""):
    for n in nodes or []:
        m = n.get("model") or model
        if _listed(n, n.get("mountpoint"), n.get("fstype")):
            out.append(_block_entry(n, n.get("mountpoint"), n.get("fstype"), m))
        _walk_blocks(n.get("children"), out, m)


def _lsblk_devices():
    code, so, _ = run(["lsblk", "-J", "-b", "-o", "PATH,LABEL,MOUNTPOINT,FSTYPE,SIZE,TYPE,RM,HOTPLUG,MODEL"], 6)
    if code != 0:
        return []
    try:
        data = json.loads(so)
    except ValueError:
        data = {}
    out = []
    _walk_blocks(data.get("blockdevices"), out)
    return out


def _mount_devices():
    out = []
    try:
        with open("/proc/self/mounts") as fh:
            for line in fh:
                dev, mp = line.split()[:2]
                if not dev.startswith("/dev/") or mp.startswith("/boot") or mp.startswith("/efi"):
                    continue
                mp = mp.replace("\\040", " ")
                free, total = fs_usage(mp)
                out.append({"n": "Sistema" if mp == "/" else os.path.basename(mp), "dev": dev, "p": mp,
                            "free": free, "total": total, "rm": mp.startswith("/run/media")})
    except OSError:
        pass
    return out


def _system_entry():
    free, total = fs_usage("/")
    return {"id": "root", "n": "Sistema", "p": "/", "kind": "system", "rm": False, "dev": "",
            "free": free, "total": total, "canUnmount": False, "canEject": False, "canMount": False}


def devices():
    if gdev.gio_ok():
        out = [_system_entry()]
        for e in gdev.snapshot():
            if e.get("p") == "/":
                continue
            # internal disks: hide tiny/system partitions that gvfs still lists (EFI, MSR…)
            if e["kind"] == "internal" and not e.get("p") and 0 < e.get("size", 0) < 2 * 1024 ** 3:
                continue
            if e.get("p"):
                e["free"], e["total"] = fs_usage(e["p"]) if not e.get("remote") or e["kind"] != "network" else (-1, -1)
                e["writable"] = os.access(e["p"], os.W_OK)
            out.append(e)
        return out
    seen, uniq = set(), []
    for e in _lsblk_devices() or _mount_devices():
        key = e.get("p") or e.get("dev")
        if key not in seen:
            seen.add(key)
            e.setdefault("id", e.get("dev") or e.get("p"))
            e.setdefault("kind", "system" if e.get("p") == "/" else ("usb" if e.get("rm") else "internal"))
            e.setdefault("canUnmount", bool(e.get("p")) and e.get("p") != "/")
            e.setdefault("canEject", bool(e.get("rm")))
            e.setdefault("canMount", not e.get("p"))
            uniq.append(e)
    uniq.sort(key=lambda e: (e.get("p") != "/", e.get("rm", False), e.get("n", "").lower()))
    return uniq


def c_places(rid, a):
    x = xdg_dirs()
    places = [{"n": os.path.basename(HOME), "p": HOME, "icon": "home"}]
    for key, icon in (("desktop", "desktop_windows"), ("documents", "description"), ("download", "download"),
                      ("pictures", "image"), ("music", "music_note"), ("videos", "movie")):
        p = x.get(key)
        if p and os.path.isdir(p) and p != HOME:
            places.append({"n": os.path.basename(p.rstrip("/")) or p, "p": p, "icon": icon})
    tcount = 0
    try:
        tcount = len(os.listdir(os.path.join(TRASH, "files")))
    except OSError:
        pass
    return {"home": HOME, "places": places, "bookmarks": gtk_bookmarks(), "devices": devices(),
            "trashCount": tcount, "tools": {k: have(k) for k in
                                            ("7z", "bsdtar", "ffprobe", "ffmpeg", "exiftool", "pdftoppm",
                                             "wl-copy", "udisksctl", "gio", "file")}}


def c_mount(rid, a):
    did = a.get("id") or a.get("dev")
    if gdev.gio_ok():
        return {"path": gdev.mount(did)}
    return {"path": gdev.udisks_mount(a["dev"])}


def c_unmount(rid, a):
    did = a.get("id") or a.get("dev")
    if gdev.gio_ok():
        gdev.unmount(did, bool(a.get("eject")))
    else:
        gdev.udisks_unmount(a["dev"], bool(a.get("eject")))
    return {}


def c_own(rid, a):
    """Make a mounted Linux filesystem (ext4, btrfs…) writable for the user: pkexec chown -R."""
    p = a["path"]
    if not os.path.isdir(p) or p == "/" or not os.path.ismount(p):
        raise ValueError("not a mounted device")
    if not have("pkexec"):
        raise RuntimeError("pkexec is not installed")
    user = "%d:%d" % (os.getuid(), os.getgid())
    code, so, err = run(["pkexec", "chown", "-R", user, "--", p] if a.get("recursive") else
                        ["pkexec", "chown", user, "--", p], 600)
    if code == 126 or code == 127:
        raise RuntimeError("CANCELLED:authorization cancelled")
    if code != 0:
        raise RuntimeError((err or so).strip()[:300] or "chown failed")
    return {"writable": os.access(p, os.W_OK)}
