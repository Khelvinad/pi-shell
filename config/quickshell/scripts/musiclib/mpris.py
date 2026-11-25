import hashlib
import threading
import time
import urllib.request
from musiclib.core import emit, log

MPRIS_XML = """
<node>
  <interface name="org.mpris.MediaPlayer2">
    <method name="Raise"/><method name="Quit"/>
    <property name="CanQuit" type="b" access="read"/>
    <property name="CanRaise" type="b" access="read"/>
    <property name="HasTrackList" type="b" access="read"/>
    <property name="Identity" type="s" access="read"/>
    <property name="DesktopEntry" type="s" access="read"/>
    <property name="SupportedUriSchemes" type="as" access="read"/>
    <property name="SupportedMimeTypes" type="as" access="read"/>
  </interface>
  <interface name="org.mpris.MediaPlayer2.Player">
    <method name="Next"/><method name="Previous"/><method name="Pause"/>
    <method name="PlayPause"/><method name="Stop"/><method name="Play"/>
    <method name="Seek"><arg direction="in" name="Offset" type="x"/></method>
    <method name="SetPosition"><arg direction="in" name="TrackId" type="o"/><arg direction="in" name="Position" type="x"/></method>
    <method name="OpenUri"><arg direction="in" name="Uri" type="s"/></method>
    <signal name="Seeked"><arg name="Position" type="x"/></signal>
    <property name="PlaybackStatus" type="s" access="read"/>
    <property name="LoopStatus" type="s" access="readwrite"/>
    <property name="Rate" type="d" access="readwrite"/>
    <property name="Shuffle" type="b" access="readwrite"/>
    <property name="Metadata" type="a{sv}" access="read"/>
    <property name="Volume" type="d" access="readwrite"/>
    <property name="Position" type="x" access="read"/>
    <property name="MinimumRate" type="d" access="read"/>
    <property name="MaximumRate" type="d" access="read"/>
    <property name="CanGoNext" type="b" access="read"/>
    <property name="CanGoPrevious" type="b" access="read"/>
    <property name="CanPlay" type="b" access="read"/>
    <property name="CanPause" type="b" access="read"/>
    <property name="CanSeek" type="b" access="read"/>
    <property name="CanControl" type="b" access="read"/>
  </interface>
</node>
"""

META_KEYS = ("title", "artist", "album", "albumartist", "art", "path", "len", "track",
             "lyrics", "lyricsSynced", "lyricLine", "lyricIndex")


class Mpris:
    def __init__(self):
        self.ok = False
        self.state = {"status": "Stopped", "loop": "None", "shuffle": False, "volume": 1.0,
                      "pos": 0, "pos_t": time.time(), "len": 0, "title": "", "artist": "", "album": "",
                      "albumartist": "", "art": "", "path": "", "track": 0, "canNext": False, "canPrev": False,
                      "lyrics": "", "lyricsSynced": False, "lyricLine": "", "lyricIndex": -1}
        self.conn = None
        self.GLib = None
        try:
            import gi
            gi.require_version("Gio", "2.0")
            from gi.repository import Gio, GLib
            self.Gio, self.GLib = Gio, GLib
        except Exception as e:
            log("MPRIS disabled (PyGObject missing):", e)
            return
        self.ok = True
        threading.Thread(target=self._run, daemon=True).start()

    def _run(self):
        Gio, GLib = self.Gio, self.GLib
        self.node = Gio.DBusNodeInfo.new_for_xml(MPRIS_XML)
        self.loop = GLib.MainLoop()

        def on_bus(conn, name):
            self.conn = conn
            for iface in self.node.interfaces:
                conn.register_object("/org/mpris/MediaPlayer2", iface, self._call, self._get, self._set)

        def on_lost(conn, name):
            log("MPRIS: couldn't acquire the name", name)

        Gio.bus_own_name(Gio.BusType.SESSION, "org.mpris.MediaPlayer2.qsmusic",
                         Gio.BusNameOwnerFlags.NONE, on_bus, None, on_lost)
        try:
            self.loop.run()
        except Exception as e:
            log("MPRIS loop:", e)

    def _pos(self):
        s = self.state
        p = s["pos"]
        if s["status"] == "Playing":
            p += int((time.time() - s["pos_t"]) * 1e6)
        if s["len"]:
            p = min(p, s["len"])
        return max(0, p)

    def _trackid(self):
        h = hashlib.md5(self.state["path"].encode("utf-8")).hexdigest() if self.state["path"] else "none"
        return "/org/qsmusic/track/" + h

    def _meta(self):
        GLib = self.GLib
        s = self.state
        m = {"mpris:trackid": GLib.Variant("o", self._trackid())}
        if s["len"]:
            m["mpris:length"] = GLib.Variant("x", int(s["len"]))
        if s["title"]:
            m["xesam:title"] = GLib.Variant("s", s["title"])
        if s["artist"]:
            m["xesam:artist"] = GLib.Variant("as", [s["artist"]])
        if s["album"]:
            m["xesam:album"] = GLib.Variant("s", s["album"])
        if s["albumartist"]:
            m["xesam:albumArtist"] = GLib.Variant("as", [s["albumartist"]])
        if s["track"]:
            m["xesam:trackNumber"] = GLib.Variant("i", int(s["track"]))
        if s["art"]:
            m["mpris:artUrl"] = GLib.Variant("s", "file://" + urllib.parse.quote(s["art"]))
        if s["path"]:
            m["xesam:url"] = GLib.Variant("s", "file://" + urllib.parse.quote(s["path"]))
        if s["lyrics"]:
            m["xesam:asText"] = GLib.Variant("s", s["lyrics"])
            m["qsmusic:lyricsSynced"] = GLib.Variant("b", bool(s["lyricsSynced"]))
            m["qsmusic:lyricIndex"] = GLib.Variant("i", int(s["lyricIndex"]))
            m["qsmusic:lyricLine"] = GLib.Variant("s", s["lyricLine"])
        return GLib.Variant("a{sv}", m)

    def _prop(self, iface, name):
        GLib, s = self.GLib, self.state
        if iface == "org.mpris.MediaPlayer2":
            return {
                "CanQuit": GLib.Variant("b", True), "CanRaise": GLib.Variant("b", True),
                "HasTrackList": GLib.Variant("b", False), "Identity": GLib.Variant("s", "Music"),
                "DesktopEntry": GLib.Variant("s", "qs-music"),
                "SupportedUriSchemes": GLib.Variant("as", ["file"]),
                "SupportedMimeTypes": GLib.Variant("as", ["audio/mpeg", "audio/flac", "audio/ogg", "audio/mp4", "audio/x-wav"]),
            }.get(name)
        has = bool(s["path"])
        return {
            "PlaybackStatus": GLib.Variant("s", s["status"]), "LoopStatus": GLib.Variant("s", s["loop"]),
            "Rate": GLib.Variant("d", 1.0), "Shuffle": GLib.Variant("b", s["shuffle"]),
            "Metadata": self._meta(), "Volume": GLib.Variant("d", float(s["volume"])),
            "Position": GLib.Variant("x", self._pos()), "MinimumRate": GLib.Variant("d", 1.0),
            "MaximumRate": GLib.Variant("d", 1.0), "CanGoNext": GLib.Variant("b", s["canNext"]),
            "CanGoPrevious": GLib.Variant("b", s["canPrev"]), "CanPlay": GLib.Variant("b", has),
            "CanPause": GLib.Variant("b", has), "CanSeek": GLib.Variant("b", has and s["len"] > 0),
            "CanControl": GLib.Variant("b", True),
        }.get(name)

    def _get(self, conn, sender, path, iface, name):
        return self._prop(iface, name)

    def _set(self, conn, sender, path, iface, name, value):
        v = value.unpack()
        if name == "LoopStatus":
            emit({"event": "mpris", "action": "Loop", "value": v})
        elif name == "Shuffle":
            emit({"event": "mpris", "action": "Shuffle", "value": bool(v)})
        elif name == "Volume":
            emit({"event": "mpris", "action": "Volume", "value": float(v)})
        return True

    def _call(self, conn, sender, path, iface, method, params, invocation):
        args = params.unpack() if params is not None else ()
        if method == "Seek":
            emit({"event": "mpris", "action": "Seek", "value": args[0] / 1e6})
        elif method == "SetPosition":
            if args[0] == self._trackid():
                emit({"event": "mpris", "action": "SetPosition", "value": args[1] / 1e6})
        elif method == "OpenUri":
            u = args[0]
            if u.startswith("file://"):
                emit({"event": "mpris", "action": "Open", "value": urllib.parse.unquote(u[7:])})
        else:
            emit({"event": "mpris", "action": method})
        invocation.return_value(None)

    def _merge(self, d):
        s, changed = self.state, {}
        for k, v in d.items():
            if k == "pos":
                s["pos"], s["pos_t"] = int(v), time.time()
            elif k in s and s[k] != v:
                s[k] = v
                changed[k] = True
        if "pos" in d and "status" in changed:
            s["pos_t"] = time.time()
        return changed

    def _changed_props(self, changed):
        props = {}
        for key, prop in (("status", "PlaybackStatus"), ("loop", "LoopStatus"), ("shuffle", "Shuffle"), ("volume", "Volume")):
            if key in changed:
                props[prop] = self._prop("x", prop)
        if any(k in changed for k in META_KEYS):
            props["Metadata"] = self._meta()
            for prop in ("CanPlay", "CanPause", "CanSeek"):
                props[prop] = self._prop("x", prop)
        for key, prop in (("canNext", "CanGoNext"), ("canPrev", "CanGoPrevious")):
            if key in changed:
                props[prop] = self._prop("x", prop)
        return props

    def _emit(self, props, seeked):
        GLib = self.GLib
        try:
            if props:
                self.conn.emit_signal(None, "/org/mpris/MediaPlayer2", "org.freedesktop.DBus.Properties",
                                      "PropertiesChanged",
                                      GLib.Variant("(sa{sv}as)", ("org.mpris.MediaPlayer2.Player", props, [])))
            if seeked:
                self.conn.emit_signal(None, "/org/mpris/MediaPlayer2", "org.mpris.MediaPlayer2.Player",
                                      "Seeked", GLib.Variant("(x)", (self._pos(),)))
        except Exception as e:
            log("MPRIS emit:", e)

    def update(self, d):
        if not self.ok:
            return

        def apply():
            seeked = d.pop("seeked", False)
            changed = self._merge(d)
            if self.conn is not None:
                self._emit(self._changed_props(changed), seeked)
            return False

        self.GLib.idle_add(apply)
