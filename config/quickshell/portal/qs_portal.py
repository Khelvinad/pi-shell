#!/usr/bin/env python3
"""Quickshell file dialogs for every app.

Owns two session-bus names:
  org.freedesktop.impl.portal.desktop.quickshell  FileChooser backend for xdg-desktop-portal
                                                  (Firefox, Chromium/Brave/Electron, GTK, Qt with the portal theme)
  org.freedesktop.FileManager1                    "Show in folder" / open folder requests

Each request becomes `qs ipc call files pick <id> <json>`; the shell opens its file explorer in picker
mode and writes $XDG_RUNTIME_DIR/qs-filepick/<id>.json when the user accepts or cancels. When the shell
is not running (or does not answer), the request is forwarded to the GTK portal backend instead, so a
dialog always appears.
"""
import json
import os
import re
import sys
import uuid
from urllib.parse import quote, unquote, urlparse

import dbus
import dbus.service
from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import Gio, GLib

PORTAL_NAME = "org.freedesktop.impl.portal.desktop.quickshell"
FC_IFACE = "org.freedesktop.impl.portal.FileChooser"
REQ_IFACE = "org.freedesktop.impl.portal.Request"
FM_NAME = "org.freedesktop.FileManager1"
FM_IFACE = "org.freedesktop.FileManager1"
GTK_NAME = os.environ.get("QS_PORTAL_GTK", "org.freedesktop.impl.portal.desktop.gtk")
DESKTOP_PATH = "/org/freedesktop/portal/desktop"

RUN_DIR = os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), "qs-filepick")
DEBUG = os.environ.get("QS_PORTAL_DEBUG") == "1"
# Tests point this at a fake `qs`
QS = os.environ.get("QS_PORTAL_QS", "qs")
FALLBACK_FM = os.environ.get("QS_PORTAL_FALLBACK_FM", "thunar")


def log(*a):
    if DEBUG:
        print("[qs-portal]", *a, file=sys.stderr, flush=True)


def clean_env():
    env = dict(os.environ)
    for k in ("GALLIUM_THREAD", "mesa_glthread", "MALLOC_CONF"):
        env.pop(k, None)
    return env


def qs_call(args, cb=None):
    """Run `qs ipc call files <args>` async; cb(ok, stdout)."""
    argv = [QS, "ipc", "call", "files"] + [str(a) for a in args]
    try:
        launcher = Gio.SubprocessLauncher.new(Gio.SubprocessFlags.STDOUT_PIPE | Gio.SubprocessFlags.STDERR_PIPE)
        p = launcher.spawnv(argv)
    except GLib.Error as e:
        log("spawn failed", e)
        if cb:
            GLib.idle_add(lambda: (cb(False, ""), False)[1])
        return

    def done(proc, res):
        try:
            _, out, err = proc.communicate_utf8_finish(res)
        except GLib.Error:
            out, err = "", ""
        ok = proc.get_if_exited() and proc.get_exit_status() == 0
        # `qs ipc call` exits 0 with "... not found." on an older running shell; no instance → exit 255
        o = (out or "").strip()
        if ok and (o.endswith("not found.") or "No running instances" in o or "No running instances" in (err or "")):
            ok = False
        log("qs", args[0], "->", ok, (out or "").strip()[:80], (err or "").strip()[:120])
        if cb:
            cb(ok, (out or "").strip())

    p.communicate_utf8_async(None, None, done)


# mime type → glob patterns (for filters given as mime types)
_MIME_GLOBS = None


def mime_globs():
    global _MIME_GLOBS
    if _MIME_GLOBS is not None:
        return _MIME_GLOBS
    m = {}
    for base in [os.path.expanduser("~/.local/share")] + os.environ.get("XDG_DATA_DIRS", "/usr/local/share:/usr/share").split(":"):
        f = os.path.join(base, "mime", "globs2")
        try:
            with open(f, encoding="utf-8") as fh:
                for line in fh:
                    if line.startswith("#"):
                        continue
                    parts = line.rstrip("\n").split(":")
                    if len(parts) >= 3:
                        m.setdefault(parts[1], set()).add(parts[2])
        except OSError:
            pass
    _MIME_GLOBS = m
    return m


def globs_for_mime(mt):
    mt = mt.strip().lower()
    g = mime_globs()
    if mt.endswith("/*"):
        pre = mt[:-1]
        out = set()
        for k, v in g.items():
            if k.startswith(pre):
                out |= v
        return sorted(out)
    if mt in ("application/octet-stream", "*/*", "*"):
        return ["*"]
    return sorted(g.get(mt, []))


def glob_to_js(gl):
    out, i = [], 0
    while i < len(gl):
        c = gl[i]
        if c == "*":
            out.append(".*")
        elif c == "?":
            out.append(".")
        elif c == "[":
            j = gl.find("]", i + 1)
            if j < 0:
                out.append("\\[")
            else:
                body = gl[i + 1:j].replace("\\", "\\\\")
                if body.startswith("!"):
                    body = "^" + body[1:]
                out.append("[" + body + "]")
                i = j
        else:
            out.append(re.escape(c) if not c.isalnum() else c)
        i += 1
    return "".join(out)


def filter_to_js(f):
    name, pats = str(f[0]), f[1]
    globs = []
    for t, p in pats:
        if int(t) == 0:
            globs.append(str(p))
        else:
            globs += globs_for_mime(str(p))
    if not globs:
        return None
    if "*" in globs:
        rx = ".*"
    else:
        rx = "^(?:" + "|".join(sorted(set(glob_to_js(g) for g in globs))) + ")$"
    shown = [g for g in globs if g != "*"][:6]
    return {"name": name, "rx": rx, "globs": shown}


def bytes_path(v):
    if v is None:
        return ""
    try:
        b = bytes(bytearray(v))
    except Exception:
        return str(v)
    return b.rstrip(b"\0").decode("utf-8", "replace")


def path_to_uri(p):
    return "file://" + quote(p, safe="/")


def uri_to_path(u):
    u = str(u)
    if u.startswith("file://"):
        return unquote(urlparse(u).path)
    return u


def py(v):
    """dbus types → plain python for json."""
    if isinstance(v, (dbus.String, str)):
        return str(v)
    if isinstance(v, dbus.Boolean):
        return bool(v)
    if isinstance(v, (dbus.Int32, dbus.UInt32, dbus.Int64, dbus.UInt64, dbus.Int16, dbus.UInt16, dbus.Byte)):
        return int(v)
    if isinstance(v, (list, tuple, dbus.Array, dbus.Struct)):
        return [py(x) for x in v]
    if isinstance(v, (dict, dbus.Dictionary)):
        return {str(k): py(x) for k, x in v.items()}
    return v


class Request(dbus.service.Object):
    def __init__(self, bus, handle, on_close):
        super().__init__(bus, handle)
        self._on_close = on_close

    @dbus.service.method(REQ_IFACE, in_signature="", out_signature="")
    def Close(self):
        log("Request.Close", self.__dbus_object_path__)
        self._on_close()


class Pick:
    """One pending dialog: shell picker with GTK fallback."""

    def __init__(self, portal, method, args, ok, err):
        self.portal = portal
        self.method = method          # OpenFile | SaveFile | SaveFiles
        self.args = args              # (handle, app_id, parent, title, options)
        self.ok, self.err = ok, err
        self.id = uuid.uuid4().hex[:16]
        self.done = False
        self.falling_back = False
        self.misses = 0
        self.resends = 0
        self.req_obj = None
        self.filters = []
        self.raw_filters = []
        self.timers = []
        self.result_file = os.path.join(RUN_DIR, self.id + ".json")
        try:
            self.req_obj = Request(portal.bus, args[0], self.close)
        except Exception as e:
            log("request export failed", e)

    def payload(self):
        handle, app_id, parent, title, o = self.args
        o = dict(o)
        mode = "save" if self.method in ("SaveFile", "SaveFiles") else "open"
        folder = bytes_path(o.get("current_folder"))
        name = str(o.get("current_name", "")) if self.method == "SaveFile" else ""
        cur_file = bytes_path(o.get("current_file"))
        if cur_file:
            folder = folder or os.path.dirname(cur_file)
            name = name or os.path.basename(cur_file)
        self.raw_filters = list(o.get("filters", []))
        self.filters = []
        js = []
        for f in self.raw_filters:
            j = filter_to_js(f)
            if j:
                self.filters.append(f)
                js.append(j)
        cur = 0
        cf = o.get("current_filter")
        if cf is not None:
            for i, f in enumerate(self.filters):
                if str(f[0]) == str(cf[0]):
                    cur = i
                    break
            else:
                j = filter_to_js(cf)
                if j:
                    self.filters.insert(0, cf)
                    js.insert(0, j)
                    cur = 0
        choices = [{"id": str(c[0]), "label": str(c[1]),
                    "options": [[str(a), str(b)] for a, b in c[2]], "value": str(c[3])}
                   for c in o.get("choices", [])]
        return {
            "mode": mode,
            "saveFiles": self.method == "SaveFiles",
            "files": [os.path.basename(bytes_path(f)) for f in o.get("files", [])],
            "multiple": bool(o.get("multiple", False)),
            "directory": bool(o.get("directory", False)) or self.method == "SaveFiles",
            "title": str(title),
            "accept": str(o.get("accept_label", "")).replace("_", ""),
            "folder": folder,
            "name": name,
            "filters": js,
            "filter": cur,
            "choices": choices,
            "app": str(app_id),
        }

    def start(self):
        try:
            os.makedirs(RUN_DIR, exist_ok=True)
        except OSError:
            pass
        self.req = json.dumps(self.payload())
        log("pick", self.id, self.method, self.req[:300])
        qs_call(["pick", self.id, self.req], self._sent)

    def _sent(self, ok, _out):
        if self.done:
            return
        if not ok:
            self.fallback()
            return
        self.timers.append(GLib.timeout_add(120, self._poll))
        self.timers.append(GLib.timeout_add_seconds(4, self._alive))

    def _poll(self):
        if self.done or self.falling_back:
            return False
        try:
            with open(self.result_file, encoding="utf-8") as fh:
                res = json.load(fh)
        except (OSError, ValueError):
            return True
        try:
            os.unlink(self.result_file)
        except OSError:
            pass
        self.finish_shell(res)
        return False

    def _alive(self):
        if self.done or self.falling_back:
            return False

        def got(ok, out):
            if self.done or self.falling_back:
                return
            if os.path.exists(self.result_file):
                return
            if ok and out.strip().strip('"') == "open":
                self.misses = 0
                return
            self.misses += 1
            # shell reloaded (picker gone) → open it again; shell gone for good → GTK dialog
            if ok and self.resends < 5:
                self.resends += 1
                log("picker lost, resending", self.id)
                qs_call(["pick", self.id, self.req])
            elif self.misses >= 3:
                self.fallback()
        qs_call(["pickState", self.id], got)
        return True

    def stop_timers(self):
        # GLib callbacks self-remove on the next invocation; no new requests
        # or fallback calls are scheduled after the phase changes.
        self.timers = []

    def finish_shell(self, res):
        r = int(res.get("response", 2))
        out = {}
        if r == 0:
            paths = res.get("paths", [])
            if self.method == "SaveFiles":
                d = paths[0] if paths else ""
                names = [bytes_path(f) for f in dict(self.args[4]).get("files", [])]
                paths = [os.path.join(d, os.path.basename(n)) for n in names]
            out["uris"] = dbus.Array([path_to_uri(p) for p in paths], signature="s")
            fi = res.get("filter", -1)
            if isinstance(fi, int) and 0 <= fi < len(self.filters):
                out["current_filter"] = self.filters[fi]
            ch = res.get("choices") or {}
            if ch:
                out["choices"] = dbus.Array([dbus.Struct((str(k), str(v)), signature="ss") for k, v in ch.items()], signature="(ss)")
            out["writable"] = dbus.Boolean(True)
        self.reply(r, out)

    def fallback(self):
        if self.done or self.falling_back:
            return
        self.falling_back = True
        self.stop_timers()
        log("fallback to gtk", self.id)
        try:
            gtk = self.portal.bus.get_object(GTK_NAME, DESKTOP_PATH)
            m = gtk.get_dbus_method(self.method, FC_IFACE)
            m(*self.args, reply_handler=lambda r, res: self.reply(int(r), res),
              error_handler=lambda e: self.reply(2, {}), timeout=7 * 86400)
        except Exception as e:
            log("gtk fallback failed", e)
            self.reply(2, {})

    def close(self):
        if self.done:
            return
        qs_call(["pickCancel", self.id])
        self.reply(1, {})

    def reply(self, r, results):
        if self.done:
            return
        self.done = True
        self.stop_timers()
        log("reply", self.id, r, dict(results).get("uris"))
        try:
            self.ok(dbus.UInt32(r), dbus.Dictionary(results, signature="sv"))
        except Exception as e:
            log("reply failed", e)
        if self.req_obj:
            try:
                self.req_obj.remove_from_connection()
            except Exception:
                pass
        self.portal.picks.pop(self.id, None)


class Portal(dbus.service.Object):
    def __init__(self, bus):
        super().__init__(bus, DESKTOP_PATH)
        self.bus = bus
        self.picks = {}

    def _pick(self, method, args, ok, err):
        p = Pick(self, method, args, ok, err)
        self.picks[p.id] = p
        p.start()

    @dbus.service.method(FC_IFACE, in_signature="osssa{sv}", out_signature="ua{sv}", async_callbacks=("ok", "err"))
    def OpenFile(self, handle, app_id, parent_window, title, options, ok, err):
        self._pick("OpenFile", (handle, app_id, parent_window, title, options), ok, err)

    @dbus.service.method(FC_IFACE, in_signature="osssa{sv}", out_signature="ua{sv}", async_callbacks=("ok", "err"))
    def SaveFile(self, handle, app_id, parent_window, title, options, ok, err):
        self._pick("SaveFile", (handle, app_id, parent_window, title, options), ok, err)

    @dbus.service.method(FC_IFACE, in_signature="osssa{sv}", out_signature="ua{sv}", async_callbacks=("ok", "err"))
    def SaveFiles(self, handle, app_id, parent_window, title, options, ok, err):
        self._pick("SaveFiles", (handle, app_id, parent_window, title, options), ok, err)

    @dbus.service.method("org.freedesktop.DBus.Properties", in_signature="ss", out_signature="v")
    def Get(self, iface, prop):
        if iface == FC_IFACE and prop == "version":
            return dbus.UInt32(4)
        raise dbus.exceptions.DBusException("org.freedesktop.DBus.Error.UnknownProperty", prop)

    @dbus.service.method("org.freedesktop.DBus.Properties", in_signature="s", out_signature="a{sv}")
    def GetAll(self, iface):
        if iface == FC_IFACE:
            return {"version": dbus.UInt32(4)}
        return {}


class FileManager(dbus.service.Object):
    """org.freedesktop.FileManager1 — browsers' "Show in folder", apps opening a directory."""

    def __init__(self, bus):
        super().__init__(bus, "/org/freedesktop/FileManager1")

    def _open_fallback(self, paths):
        try:
            Gio.Subprocess.new([FALLBACK_FM] + paths, Gio.SubprocessFlags.NONE)
        except GLib.Error as e:
            log("fallback fm failed", e)

    def _send(self, fn, paths):
        paths = [p for p in paths if p]
        if not paths:
            return

        def step(i):
            if i >= len(paths):
                return
            qs_call([fn, paths[i]], lambda ok, _o: (step(i + 1) if ok else self._open_fallback(paths[i:])))
        step(0)

    @dbus.service.method(FM_IFACE, in_signature="ass", out_signature="")
    def ShowFolders(self, uris, startup_id):
        self._send("open", [uri_to_path(u) for u in uris])

    @dbus.service.method(FM_IFACE, in_signature="ass", out_signature="")
    def ShowItems(self, uris, startup_id):
        self._send("reveal", [uri_to_path(u) for u in uris][:8])

    @dbus.service.method(FM_IFACE, in_signature="ass", out_signature="")
    def ShowItemProperties(self, uris, startup_id):
        self._send("reveal", [uri_to_path(u) for u in uris][:1])


def main():
    DBusGMainLoop(set_as_default=True)
    bus = dbus.SessionBus()
    flags = dbus.bus.NAME_FLAG_REPLACE_EXISTING | dbus.bus.NAME_FLAG_ALLOW_REPLACEMENT
    portal = Portal(bus)
    fm = FileManager(bus)
    names = [dbus.service.BusName(PORTAL_NAME, bus, do_not_queue=True)]
    if os.environ.get("QS_PORTAL_NO_FM") != "1":
        try:
            r = bus.request_name(FM_NAME, flags)
            log("FileManager1 request_name ->", r)
        except dbus.exceptions.DBusException as e:
            log("FileManager1 name not taken", e)
    log("ready")
    _keep = (portal, fm, names)
    GLib.MainLoop().run()


if __name__ == "__main__":
    main()
