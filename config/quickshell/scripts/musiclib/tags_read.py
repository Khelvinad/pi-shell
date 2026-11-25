import base64
try:
    import mutagen
    from mutagen import File as MFile
    HAVE_MUTAGEN = True
except Exception:  # pragma: no cover
    mutagen = None
    MFile = None
    HAVE_MUTAGEN = False
from musiclib.core import log, sniff_mime

FIELDS = ("title", "artist", "album", "albumartist", "track", "tracktotal",
          "disc", "disctotal", "year", "genre", "composer", "comment", "lyrics")

VORBIS_MAP = {"title": "title", "artist": "artist", "album": "album", "albumartist": "albumartist",
              "year": "date", "genre": "genre", "composer": "composer", "comment": "comment"}

MP4_MAP = {"title": "\xa9nam", "artist": "\xa9ART", "album": "\xa9alb", "albumartist": "aART",
           "year": "\xa9day", "genre": "\xa9gen", "composer": "\xa9wrt", "comment": "\xa9cmt",
           "lyrics": "\xa9lyr"}

ID3_MAP = {"title": "TIT2", "artist": "TPE1", "album": "TALB", "albumartist": "TPE2",
           "year": "TDRC", "genre": "TCON", "composer": "TCOM"}

ASF_MAP = {"title": "Title", "artist": "Author", "album": "WM/AlbumTitle", "albumartist": "WM/AlbumArtist",
           "year": "WM/Year", "genre": "WM/Genre", "composer": "WM/Composer", "lyrics": "WM/Lyrics",
           "comment": "Description"}


def _s(v):
    if v is None:
        return ""
    if isinstance(v, (list, tuple)):
        out = []
        for x in v:
            x = _s(x)
            if x and x not in out:
                out.append(x)
        return "; ".join(out)
    if hasattr(v, "text") and not isinstance(v, str):
        return _s(v.text)
    if isinstance(v, bytes):
        try:
            return v.decode("utf-8", "replace")
        except Exception:
            return ""
    return str(v).strip()


def split_num(v):
    s = _s(v)
    if not s:
        return "", ""
    if "/" in s:
        a, b = s.split("/", 1)
        return a.strip(), b.strip()
    return s, ""


def _kind(f):
    n = type(f).__name__
    if n in ("MP3", "TrueAudio", "EasyMP3"):
        return "id3"
    if n in ("WAVE", "AIFF", "DSF"):
        return "id3"
    if n == "FLAC":
        return "flac"
    if n in ("OggVorbis", "OggOpus", "OggFLAC", "OggSpeex", "OggTheora"):
        return "ogg"
    if n in ("MP4", "EasyMP4"):
        return "mp4"
    if n == "ASF":
        return "asf"
    if n in ("APEv2File", "MonkeysAudio", "WavPack", "Musepack", "OptimFROG"):
        return "ape"
    return "other"


def _id3_text_frames(t, tags, want_lyrics):
    for key in t.keys():
        if key.startswith("COMM") and not tags["comment"]:
            fr = t[key]
            if getattr(fr, "desc", "") in ("", "Comment"):
                tags["comment"] = _s(fr)
        if key.startswith("USLT") and want_lyrics and not tags["lyrics"]:
            tags["lyrics"] = str(t[key].text or "")
        if key.startswith("SYLT") and want_lyrics and not tags["lyrics"]:
            try:
                tags["lyrics"] = "\n".join(
                    "[%02d:%05.2f]%s" % (ms // 60000, (ms % 60000) / 1000.0, txt)
                    for txt, ms in t[key].text)
            except Exception:
                pass


def _read_id3(f, t, tags, want_cover, want_lyrics):
    for k, fr in ID3_MAP.items():
        if fr in t:
            tags[k] = _s(t[fr])
    tags["track"], tags["tracktotal"] = split_num(t.get("TRCK"))
    tags["disc"], tags["disctotal"] = split_num(t.get("TPOS"))
    _id3_text_frames(t, tags, want_lyrics)
    if want_cover:
        pics = [t[k] for k in t.keys() if k.startswith("APIC")]
        pics.sort(key=lambda p: 0 if getattr(p, "type", 0) == 3 else 1)
        if pics:
            return pics[0].data, pics[0].mime
    return b"", ""


def _vorbis_cover(f, t, kind):
    pics = list(f.pictures) if kind == "flac" else []
    if not pics and "metadata_block_picture" in t:
        from mutagen.flac import Picture
        for b64 in t["metadata_block_picture"]:
            try:
                pics.append(Picture(base64.b64decode(b64)))
            except Exception:
                pass
    if pics:
        pics.sort(key=lambda p: 0 if p.type == 3 else 1)
        return pics[0].data, pics[0].mime
    if "coverart" in t:
        try:
            cover = base64.b64decode(t["coverart"][0])
            return cover, _s(t.get("coverartmime")) or sniff_mime(cover)
        except Exception:
            pass
    return b"", ""


def _read_vorbis(f, t, tags, want_cover, want_lyrics):
    for k, vk in VORBIS_MAP.items():
        if vk in t:
            tags[k] = _s(t[vk])
    if not tags["year"] and "year" in t:
        tags["year"] = _s(t["year"])
    tn, tt = split_num(t.get("tracknumber"))
    tags["track"] = tn
    tags["tracktotal"] = _s(t.get("tracktotal")) or _s(t.get("totaltracks")) or tt
    dn, dt = split_num(t.get("discnumber"))
    tags["disc"] = dn
    tags["disctotal"] = _s(t.get("disctotal")) or _s(t.get("totaldiscs")) or dt
    if want_lyrics:
        for lk in ("lyrics", "unsyncedlyrics", "unsynced lyrics", "syncedlyrics"):
            if lk in t:
                tags["lyrics"] = "\n".join(t[lk])
                break
    return _vorbis_cover(f, t, _kind(f)) if want_cover else (b"", "")


def _read_mp4(f, t, tags, want_cover, want_lyrics):
    for k, vk in MP4_MAP.items():
        if vk in t and (k != "lyrics" or want_lyrics):
            tags[k] = _s(t[vk])
    if "trkn" in t and t["trkn"]:
        a, b = t["trkn"][0]
        tags["track"], tags["tracktotal"] = (str(a) if a else ""), (str(b) if b else "")
    if "disk" in t and t["disk"]:
        a, b = t["disk"][0]
        tags["disc"], tags["disctotal"] = (str(a) if a else ""), (str(b) if b else "")
    if want_cover and "covr" in t and t["covr"]:
        c = t["covr"][0]
        return bytes(c), "image/png" if getattr(c, "imageformat", 0) == 14 else "image/jpeg"
    return b"", ""


def _asf_cover(raw):
    def skip(b, i):
        while i + 1 < len(b) and b[i:i + 2] != b"\x00\x00":
            i += 2
        return i + 2
    j = skip(raw, 5)
    return raw[skip(raw, j):], raw[5:j - 2].decode("utf-16-le", "ignore")


def _read_asf(f, t, tags, want_cover, want_lyrics):
    for k, vk in ASF_MAP.items():
        if vk in t and (k != "lyrics" or want_lyrics):
            tags[k] = _s([x.value for x in t[vk]])
    tags["track"], tags["tracktotal"] = split_num(_s([x.value for x in t.get("WM/TrackNumber", [])]))
    tags["disc"], tags["disctotal"] = split_num(_s([x.value for x in t.get("WM/PartOfSet", [])]))
    if want_cover and "WM/Picture" in t:
        try:
            return _asf_cover(t["WM/Picture"][0].value)
        except Exception:
            pass
    return b"", ""


APE_MAP = {"title": "Title", "artist": "Artist", "album": "Album", "albumartist": "Album Artist",
           "year": "Year", "genre": "Genre", "composer": "Composer", "comment": "Comment", "lyrics": "Lyrics"}


def _read_ape(f, t, tags, want_cover, want_lyrics):
    for k, vk in APE_MAP.items():
        if vk in t:
            tags[k] = _s(str(t[vk]))
    tags["track"], tags["tracktotal"] = split_num(str(t.get("Track", "")))
    tags["disc"], tags["disctotal"] = split_num(str(t.get("Disc", "")))
    if want_cover and "Cover Art (Front)" in t:
        v = t["Cover Art (Front)"].value
        k = v.find(b"\x00")
        cover = v[k + 1:] if k >= 0 else v
        return cover, sniff_mime(cover)
    return b"", ""


READERS = {"id3": _read_id3, "flac": _read_vorbis, "ogg": _read_vorbis, "mp4": _read_mp4, "asf": _read_asf, "ape": _read_ape}


def _open(path):
    if not HAVE_MUTAGEN:
        return None
    try:
        return MFile(path)
    except Exception as e:
        log("couldn't read", path, e)
        return None


def read_tags(path, want_cover=True, want_lyrics=True):
    tags = {k: "" for k in FIELDS}
    cover, cmime, dur = b"", "", 0.0
    f = _open(path)
    if f is None:
        return tags, cover, cmime, dur
    try:
        dur = float(getattr(f.info, "length", 0) or 0)
    except Exception:
        dur = 0.0
    reader = READERS.get(_kind(f))
    try:
        if reader and f.tags is not None:
            cover, cmime = reader(f, f.tags, tags, want_cover, want_lyrics)
    except Exception as e:
        log("error reading tags", path, e)
    if want_cover and cover and not cmime:
        cmime = sniff_mime(cover)
    return tags, cover, cmime, dur
