"""Devices for the file explorer via GIO's volume monitor (gvfs: udisks2, MTP, gphoto2, AFC…).

Covers USB sticks, external disks, SD cards, optical discs, phones (MTP / iPhone AFC), cameras (PTP)
and network mounts, with live add/remove events instead of polling. Mount / unmount / eject go
through gvfs too (polkit asks for the password on internal disks; the shell is the polkit agent).

All GIO objects live in one thread with its own GLib main loop; command threads hand work to it
with `_in_loop()`. When GIO is unavailable it falls back to lsblk + udisksctl.
"""
import os
import re
import threading
import time

from qsbackend import emit, have, run

try:
    import gi
    gi.require_version("Gio", "2.0")
    from gi.repository import Gio, GLib
except Exception:  # pragma: no cover - no PyGObject
    Gio = GLib = None

UID = os.getuid()
GVFS_ROOT = "/run/user/%d/gvfs" % UID

_ctx = None
_mon = None
_ready = threading.Event()
_lock = threading.Lock()
_snapshot = []          # list of dicts, without usage numbers
_ok = False
_auto_tried = set()     # volume ids already auto-mounted once
_started = False


def is_remote(path):
    """Slow, non-local filesystems (MTP/PTP/network through gvfs-fuse)."""
    return bool(path) and (path == GVFS_ROOT or path.startswith(GVFS_ROOT + "/"))


def _icon_names(obj):
    names = []
    for getter in ("get_symbolic_icon", "get_icon"):
        try:
            ic = getattr(obj, getter)()
            if ic and hasattr(ic, "get_names"):
                names += list(ic.get_names())
        except Exception:
            pass
    return " ".join(names).lower()


def _kind(vol, mnt, drive, uri):
    icons = _icon_names(vol or mnt) + " " + (_icon_names(drive) if drive else "")
    if uri.startswith("mtp:") or "phone" in icons:
        return "phone"
    if uri.startswith("afc:"):
        return "phone"
    if uri.startswith("gphoto2:") or "camera" in icons:
        return "camera"
    if "optical" in icons or "media-optical" in icons:
        return "optical"
    if uri.startswith(("smb:", "sftp:", "ftp:", "dav:", "davs:", "nfs:", "afp:", "ssh:")):
        return "network"
    if "flash" in icons or "media-removable" in icons or "sdcard" in icons:
        return "usb"
    if drive is not None:
        try:
            if drive.is_removable() or drive.is_media_removable() or drive.can_eject():
                return "usb" if "usb" in icons or "removable" in icons or "flash" in icons else "external"
        except Exception:
            pass
        return "internal"
    return "other"


def _vol_id(vol):
    for k in ("uuid", "unix-device", "label", "class"):
        try:
            v = vol.get_identifier(k)
        except Exception:
            v = None
        if v and k != "class":
            return "v:%s:%s" % (k, v)
    try:
        ar = vol.get_activation_root()
        if ar:
            return "v:uri:" + ar.get_uri()
    except Exception:
        pass
    return "v:name:" + (vol.get_name() or "")


def _mnt_id(mnt):
    try:
        return "m:" + mnt.get_root().get_uri()
    except Exception:
        return "m:" + (mnt.get_name() or "")


def _entry_for(vol, mnt):
    drive = None
    try:
        drive = (vol.get_drive() if vol else None) or (mnt.get_drive() if mnt else None)
    except Exception:
        pass
    uri = ""
    path = ""
    if mnt is not None:
        try:
            root = mnt.get_root()
            uri = root.get_uri() or ""
            path = root.get_path() or ""
        except Exception:
            pass
    if not uri and vol is not None:
        try:
            ar = vol.get_activation_root()
            uri = ar.get_uri() if ar else ""
        except Exception:
            pass
    dev = ""
    label = ""
    if vol is not None:
        try:
            dev = vol.get_identifier("unix-device") or ""
            label = vol.get_identifier("label") or ""
        except Exception:
            pass
    kind = _kind(vol, mnt, drive, uri)
    name = (vol.get_name() if vol else None) or (mnt.get_name() if mnt else "") or os.path.basename(path) or dev
    can_eject = can_unmount = can_mount = False
    try:
        can_mount = bool(vol and vol.can_mount() and mnt is None)
        can_unmount = bool(mnt and mnt.can_unmount())
        can_eject = bool((mnt and mnt.can_eject()) or (vol and vol.can_eject())
                         or (drive and (drive.can_eject() or drive.can_stop())))
    except Exception:
        pass
    drive_name = ""
    try:
        drive_name = drive.get_name() if drive else ""
    except Exception:
        pass
    e = {
        "id": _vol_id(vol) if vol is not None else _mnt_id(mnt),
        "n": name, "label": label, "dev": dev, "p": path, "uri": uri, "kind": kind,
        "drive": drive_name,
        "rm": kind not in ("internal", "other"),
        "remote": is_remote(path) or kind in ("phone", "camera", "network"),
        "canMount": can_mount, "canUnmount": can_unmount, "canEject": can_eject,
        "fs": "", "size": 0,
    }
    if not uri.startswith("file:") and uri and not path:
        e["noLocal"] = True
    return e


_ORDER = {"system": 0, "usb": 1, "external": 2, "phone": 3, "camera": 4, "optical": 5, "network": 6, "internal": 7, "other": 8}


def _build():
    out, seen_mounts = [], set()
    for vol in _mon.get_volumes():
        mnt = vol.get_mount()
        e = _entry_for(vol, mnt)
        if mnt is not None:
            seen_mounts.add(_mnt_id(mnt))
        out.append(e)
    for mnt in _mon.get_mounts():
        if mnt.get_volume() is not None or _mnt_id(mnt) in seen_mounts:
            continue
        try:
            if mnt.is_shadowed():
                continue
        except Exception:
            pass
        e = _entry_for(None, mnt)
        if e["p"].startswith(("/boot", "/efi")):
            continue
        out.append(e)
    _fill_block_info(out)
    out.sort(key=lambda e: (_ORDER.get(e["kind"], 9), e["n"].lower()))
    return out


def _fill_block_info(entries):
    """fs type / size / label from lsblk for block devices (gvfs doesn't expose them)."""
    devs = [e for e in entries if e.get("dev")]
    if not devs:
        return
    code, so, _ = run(["lsblk", "-J", "-b", "-o", "PATH,LABEL,FSTYPE,SIZE,RM,HOTPLUG,TRAN"], 4)
    if code != 0:
        return
    import json
    info = {}

    def walk(nodes, tran=""):
        for n in nodes or []:
            t = n.get("tran") or tran
            info[n.get("path")] = (n, t)
            walk(n.get("children"), t)
    try:
        walk(json.loads(so).get("blockdevices"))
    except ValueError:
        return
    for e in devs:
        n, tran = info.get(e["dev"], ({}, ""))
        e["fs"] = n.get("fstype") or ""
        e["size"] = int(n.get("size") or 0)
        if not e["label"]:
            e["label"] = n.get("label") or ""
        if tran == "usb" and e["kind"] in ("internal", "external", "other"):
            e["kind"] = "usb" if (n.get("rm") or e["size"] < 300e9) else "external"
            e["rm"] = True
        if e["kind"] == "internal" and (n.get("hotplug") or n.get("rm")):
            e["kind"] = "external"
            e["rm"] = True
        # "382 GB Volume" → let the UI name unlabeled volumes in its own language
        if not e["label"] and re.match(r"^[\d.,]+\s*[kMGT]?B\s+Volume$", e["n"]):
            e["unnamed"] = True


def _refresh(reason=None, added=None):
    global _snapshot
    try:
        snap = _build()
    except Exception as ex:
        emit({"event": "log", "msg": "devices: %s" % ex})
        return False
    with _lock:
        changed = snap != _snapshot
        _snapshot = snap
    if changed or added:
        ev = {"event": "devices"}
        if added:
            ev["added"] = added
        emit(ev)
    return False


_pending = [None]


def _schedule(added=None):
    if added:
        _pending_added.append(added)
    if _pending[0] is not None:
        return
    src = GLib.timeout_source_new(350)

    def fire():
        _pending[0] = None
        ad = list(_pending_added)
        _pending_added.clear()
        _refresh(added=ad or None)
        return False
    src.set_callback(fire)
    src.attach(_ctx)
    _pending[0] = src


_pending_added = []


def _should_automount(vol):
    try:
        if not vol.can_mount() or vol.get_mount() is not None:
            return False
        if vol.should_automount():
            return True
        drive = vol.get_drive()
        return bool(drive and (drive.is_removable() or drive.is_media_removable()))
    except Exception:
        return False


def _on_volume_added(_m, vol):
    name = vol.get_name() or ""
    vid = _vol_id(vol)
    if vid not in _auto_tried and _should_automount(vol):
        _auto_tried.add(vid)
        op = Gio.MountOperation()
        op.connect("ask-password", lambda o, *a: o.reply(Gio.MountOperationResult.ABORTED))

        def done(v, res):
            try:
                v.mount_finish(res)
            except GLib.Error as ex:
                emit({"event": "deviceError", "name": name, "error": _err_text(ex)})
            _schedule()
        try:
            vol.mount(Gio.MountMountFlags.NONE, op, None, done)
        except Exception:
            pass
    _schedule(added=name)


def _on_change(*_a):
    _schedule()


def _loop_main():
    global _ctx, _mon, _ok
    _ctx = GLib.MainContext.new()
    _ctx.push_thread_default()
    try:
        _mon = Gio.VolumeMonitor.get()
        _mon.connect("volume-added", _on_volume_added)
        for sig in ("volume-removed", "volume-changed", "mount-added", "mount-removed", "mount-changed",
                    "drive-connected", "drive-disconnected", "drive-changed"):
            _mon.connect(sig, _on_change)
        # volumes present at start count as already handled (don't remount what the user unmounted)
        for v in _mon.get_volumes():
            _auto_tried.add(_vol_id(v))
        _ok = True
        _refresh()
    except Exception as ex:
        emit({"event": "log", "msg": "devices: gio monitor failed: %s" % ex})
        _ok = False
    _ready.set()
    if _ok:
        GLib.MainLoop(_ctx).run()


def start():
    global _started
    if _started:
        return
    _started = True
    if Gio is None:
        _ready.set()
        return
    threading.Thread(target=_loop_main, daemon=True, name="devices").start()


def _in_loop(fn, timeout=None):
    """Run fn(done) in the GIO thread; fn calls done(result_or_exception). Blocks the caller."""
    box, ev = {}, threading.Event()

    def done(r):
        box["r"] = r
        ev.set()

    def call():
        try:
            fn(done)
        except Exception as ex:
            done(ex)
        return False
    src = GLib.idle_source_new()
    src.set_callback(call)
    src.attach(_ctx)
    if not ev.wait(timeout):
        raise TimeoutError("the device did not answer")
    r = box.get("r")
    if isinstance(r, Exception):
        raise r
    return r


def _err_text(ex):
    msg = getattr(ex, "message", None) or str(ex)
    if isinstance(ex, GLib.Error):
        if ex.matches(Gio.io_error_quark(), Gio.IOErrorEnum.BUSY):
            return "BUSY:" + msg
        if ex.matches(Gio.io_error_quark(), Gio.IOErrorEnum.FAILED_HANDLED):
            return "CANCELLED:" + msg
    if "encrypted" in msg.lower() or "password" in msg.lower():
        return "LOCKED:" + msg
    return msg


def _find(did):
    for vol in _mon.get_volumes():
        if _vol_id(vol) == did:
            return vol, vol.get_mount()
    for mnt in _mon.get_mounts():
        if _mnt_id(mnt) == did:
            return mnt.get_volume(), mnt
    # by unix device or mount path (old callers)
    for vol in _mon.get_volumes():
        try:
            if did and (vol.get_identifier("unix-device") == did):
                return vol, vol.get_mount()
        except Exception:
            pass
        m = vol.get_mount()
        if m is not None and m.get_root().get_path() == did:
            return vol, m
    raise LookupError("device not found (was it disconnected?)")


def _op():
    op = Gio.MountOperation()
    op.connect("ask-password", lambda o, *a: o.reply(Gio.MountOperationResult.ABORTED))
    # a process keeps the device busy: don't force, report it
    op.connect("show-processes", lambda o, *a: o.reply(Gio.MountOperationResult.ABORTED))
    op.connect("ask-question", lambda o, *a: o.reply(Gio.MountOperationResult.ABORTED))
    return op


def gio_ok():
    _ready.wait(5)
    return _ok


def snapshot():
    _ready.wait(5)
    with _lock:
        return [dict(e) for e in _snapshot]


def mount(did):
    def fn(done):
        vol, mnt = _find(did)
        if mnt is not None:
            done(mnt.get_root().get_path() or "")
            return
        if vol is None:
            raise LookupError("nothing to mount")

        def cb(v, res):
            try:
                v.mount_finish(res)
                m = v.get_mount()
                done((m.get_root().get_path() if m else "") or "")
            except GLib.Error as ex:
                done(RuntimeError(_err_text(ex)))
        vol.mount(Gio.MountMountFlags.NONE, _op(), None, cb)
    path = _in_loop(fn, 120)
    _wait_refresh()
    return path


def unmount(did, eject=False):
    def fn(done):
        vol, mnt = _find(did)
        drive = None
        try:
            drive = (vol.get_drive() if vol else None) or (mnt.get_drive() if mnt else None)
        except Exception:
            pass

        def fin(obj, res, kind):
            try:
                getattr(obj, kind + "_finish")(res)
                done(True)
            except GLib.Error as ex:
                done(RuntimeError(_err_text(ex)))
        flags = Gio.MountUnmountFlags.NONE
        if eject:
            if drive is not None and drive.can_eject():
                drive.eject_with_operation(flags, _op(), None, lambda o, r: fin(o, r, "eject_with_operation"))
                return
            if vol is not None and vol.can_eject():
                vol.eject_with_operation(flags, _op(), None, lambda o, r: fin(o, r, "eject_with_operation"))
                return
            if mnt is not None and mnt.can_eject():
                mnt.eject_with_operation(flags, _op(), None, lambda o, r: fin(o, r, "eject_with_operation"))
                return
            if drive is not None and drive.can_stop():
                # unmount first, then power the disk off
                def after(o, r):
                    try:
                        o.unmount_with_operation_finish(r)
                    except GLib.Error as ex:
                        done(RuntimeError(_err_text(ex)))
                        return
                    drive.stop(Gio.MountUnmountFlags.NONE, _op(), None, lambda d, rr: fin(d, rr, "stop"))
                if mnt is not None:
                    mnt.unmount_with_operation(flags, _op(), None, after)
                else:
                    drive.stop(flags, _op(), None, lambda d, rr: fin(d, rr, "stop"))
                return
        if mnt is None:
            done(True)
            return
        mnt.unmount_with_operation(flags, _op(), None, lambda o, r: fin(o, r, "unmount_with_operation"))
    _in_loop(fn, 180)
    _wait_refresh()
    return True


def _wait_refresh():
    """Make the next places() call see the new state without waiting for the debounce."""
    try:
        _in_loop(lambda done: (_refresh(), done(True)), 10)
    except Exception:
        pass


# fallback without GIO: lsblk + udisksctl

def udisks_mount(dev):
    if not have("udisksctl"):
        raise RuntimeError("udisksctl is not installed")
    code, so, err = run(["udisksctl", "mount", "-b", dev], 60)
    if code != 0:
        raise RuntimeError((err or so).strip()[:300])
    return so.strip().split(" at ", 1)[-1].rstrip(".") if " at " in so else ""


def udisks_unmount(dev, eject):
    if not have("udisksctl"):
        raise RuntimeError("udisksctl is not installed")
    code, so, err = run(["udisksctl", "unmount", "-b", dev], 60)
    if code != 0:
        raise RuntimeError((err or so).strip()[:300])
    if eject:
        run(["udisksctl", "power-off", "-b", dev], 30)
    return True
