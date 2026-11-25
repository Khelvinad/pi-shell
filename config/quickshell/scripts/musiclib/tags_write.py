import base64
import os
try:
    import mutagen
    from mutagen import File as MFile
    HAVE_MUTAGEN = True
except Exception:  # pragma: no cover
    mutagen = None
    MFile = None
    HAVE_MUTAGEN = False
from musiclib.core import mime_ext, sniff_mime
from musiclib.covers import _img_size, read_image
from musiclib.tags_read import ASF_MAP, ID3_MAP, MP4_MAP, VORBIS_MAP, _kind, read_tags


def _num(a, b):
    a, b = (a or "").strip(), (b or "").strip()
    if not a:
        return ""
    return a + ("/" + b if b else "")


def _int(v):
    try:
        return int(str(v).split("/")[0].strip())
    except Exception:
        return 0


class _Edit:
    def __init__(self, path, changes, cover_mode, data, mime):
        self.changes, self.cover_mode, self.data, self.mime = changes, cover_mode, data, mime
        self.cur = read_tags(path, want_cover=False, want_lyrics=False)[0]
        self.touch_track = "track" in changes or "tracktotal" in changes
        self.touch_disc = "disc" in changes or "disctotal" in changes

    def merged(self, a, b):
        return (self.changes.get(a, self.cur.get(a, "")), self.changes.get(b, self.cur.get(b, "")))

    @property
    def cover_changes(self):
        return self.cover_mode in ("set", "remove")


def _drop(t, *keys):
    for k in keys:
        if k in t:
            del t[k]


def _set_mapped(t, mapping, changes, wrap):
    for k, vk in mapping.items():
        if k in changes:
            _drop(t, vk)
            if changes[k]:
                t[vk] = wrap(changes[k])


def _id3_numbers(t, e, id3):
    for touched, frame, pair in ((e.touch_track, "TRCK", ("track", "tracktotal")), (e.touch_disc, "TPOS", ("disc", "disctotal"))):
        if not touched:
            continue
        t.delall(frame)
        v = _num(*e.merged(*pair))
        if v:
            t.add(getattr(id3, frame)(encoding=3, text=[v]))


def _id3_comment_lyrics(t, e, id3):
    if "comment" in e.changes:
        for key in [k for k in t.keys() if k.startswith("COMM")]:
            del t[key]
        if e.changes["comment"]:
            t.add(id3.COMM(encoding=3, lang="eng", desc="", text=[e.changes["comment"]]))
    if "lyrics" in e.changes:
        t.delall("USLT")
        t.delall("SYLT")
        if e.changes["lyrics"]:
            t.add(id3.USLT(encoding=3, lang="eng", desc="", text=e.changes["lyrics"]))


def _write_id3(f, e):
    from mutagen import id3
    t = f.tags
    for k, fr in ID3_MAP.items():
        if k in e.changes:
            t.delall(fr)
            if e.changes[k]:
                t.add(getattr(id3, fr)(encoding=3, text=[e.changes[k]]))
    _id3_numbers(t, e, id3)
    _id3_comment_lyrics(t, e, id3)
    if e.cover_changes:
        t.delall("APIC")
        if e.cover_mode == "set":
            t.add(id3.APIC(encoding=3, mime=e.mime, type=3, desc="Cover", data=e.data))
    if type(f).__name__ == "MP3":
        f.save(v2_version=3 if _prefers_v23(t) else 4)
    else:
        f.save()


def _vorbis_numbers(t, e):
    for touched, keys, pair in ((e.touch_track, ("tracknumber", "tracktotal", "totaltracks"), ("track", "tracktotal")),
                                (e.touch_disc, ("discnumber", "disctotal", "totaldiscs"), ("disc", "disctotal"))):
        if not touched:
            continue
        a, b = e.merged(*pair)
        _drop(t, *keys)
        if a:
            t[keys[0]] = [a]
        if b:
            t[keys[1]] = [b]


def _vorbis_cover(f, t, e, kind):
    from mutagen.flac import Picture
    _drop(t, "metadata_block_picture", "coverart", "coverartmime")
    if kind == "flac":
        f.clear_pictures()
    if e.cover_mode != "set":
        return
    pic = Picture()
    pic.type, pic.mime, pic.desc, pic.data = 3, e.mime, "Cover", e.data
    pic.width, pic.height, pic.depth = _img_size(e.data)
    if kind == "flac":
        f.add_picture(pic)
    else:
        t["metadata_block_picture"] = [base64.b64encode(pic.write()).decode("ascii")]


def _write_vorbis(f, e, kind):
    t = f.tags
    for k, vk in VORBIS_MAP.items():
        if k in e.changes:
            _drop(t, *([vk, "year"] if k == "year" else [vk]))
            if e.changes[k]:
                t[vk] = [e.changes[k]]
    _vorbis_numbers(t, e)
    if "lyrics" in e.changes:
        _drop(t, "lyrics", "unsyncedlyrics", "unsynced lyrics", "syncedlyrics")
        if e.changes["lyrics"]:
            t["lyrics"] = [e.changes["lyrics"]]
    if e.cover_changes:
        _vorbis_cover(f, t, e, kind)
    f.save()


def _write_mp4(f, e):
    from mutagen.mp4 import MP4Cover
    t = f.tags
    _set_mapped(t, MP4_MAP, e.changes, lambda v: [v])
    for touched, key, pair in ((e.touch_track, "trkn", ("track", "tracktotal")), (e.touch_disc, "disk", ("disc", "disctotal"))):
        if touched:
            a, b = e.merged(*pair)
            _drop(t, key)
            if _int(a):
                t[key] = [(_int(a), _int(b))]
    if e.cover_changes:
        _drop(t, "covr")
        if e.cover_mode == "set":
            fmt = MP4Cover.FORMAT_PNG if e.mime == "image/png" else MP4Cover.FORMAT_JPEG
            t["covr"] = [MP4Cover(e.data, imageformat=fmt)]
    f.save()


def _write_asf(f, e):
    from mutagen.asf import ASFUnicodeAttribute, ASFByteArrayAttribute
    import struct
    t = f.tags
    _set_mapped(t, ASF_MAP, e.changes, lambda v: [ASFUnicodeAttribute(v)])
    if e.touch_track:
        a = e.merged("track", "tracktotal")[0]
        _drop(t, "WM/TrackNumber")
        if a:
            t["WM/TrackNumber"] = [ASFUnicodeAttribute(a)]
    if e.touch_disc:
        v = _num(*e.merged("disc", "disctotal"))
        _drop(t, "WM/PartOfSet")
        if v:
            t["WM/PartOfSet"] = [ASFUnicodeAttribute(v)]
    if e.cover_changes:
        _drop(t, "WM/Picture")
        if e.cover_mode == "set":
            raw = struct.pack("<bI", 3, len(e.data)) + (e.mime + "\0").encode("utf-16-le") + "\0".encode("utf-16-le") + e.data
            t["WM/Picture"] = [ASFByteArrayAttribute(raw)]
    f.save()


APE_MAP = {"title": "Title", "artist": "Artist", "album": "Album", "albumartist": "Album Artist",
           "year": "Year", "genre": "Genre", "composer": "Composer", "comment": "Comment", "lyrics": "Lyrics"}


def _write_ape(f, e):
    from mutagen.apev2 import APEValue, BINARY
    t = f.tags
    _set_mapped(t, APE_MAP, e.changes, lambda v: v)
    for touched, key, pair in ((e.touch_track, "Track", ("track", "tracktotal")), (e.touch_disc, "Disc", ("disc", "disctotal"))):
        if touched:
            v = _num(*e.merged(*pair))
            _drop(t, key)
            if v:
                t[key] = v
    if e.cover_changes:
        _drop(t, "Cover Art (Front)")
        if e.cover_mode == "set":
            t["Cover Art (Front)"] = APEValue(b"cover" + mime_ext(e.mime, e.data).encode() + b"\x00" + e.data, BINARY)
    f.save()


WRITERS = {"id3": _write_id3, "flac": lambda f, e: _write_vorbis(f, e, "flac"), "ogg": lambda f, e: _write_vorbis(f, e, "ogg"),
           "mp4": _write_mp4, "asf": _write_asf, "ape": _write_ape}


def _cover_payload(cover_mode, cover_file, cover_data):
    if cover_mode != "set":
        return b"", ""
    if cover_data:
        return cover_data, sniff_mime(cover_data)
    return read_image(cover_file)


def write_tags(path, changes, cover_mode="keep", cover_file="", cover_data=None):
    if not HAVE_MUTAGEN:
        raise RuntimeError("python-mutagen is missing (pacman -S python-mutagen)")
    if not os.access(path, os.W_OK):
        raise PermissionError("no write permission: " + os.path.basename(path))
    f = MFile(path)
    if f is None:
        raise ValueError("unsupported format: " + os.path.basename(path))
    writer = WRITERS.get(_kind(f))
    if not writer:
        raise ValueError("can't write tags in this format: " + os.path.splitext(path)[1])
    data, mime = _cover_payload(cover_mode, cover_file, cover_data)
    e = _Edit(path, changes, cover_mode, data, mime)
    if f.tags is None:
        f.add_tags()
    writer(f, e)


def _prefers_v23(t):
    try:
        return t.version[1] == 3
    except Exception:
        return False
