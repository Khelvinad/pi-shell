import json
import os
import stat
import tarfile
import zipfile
from qsbackend import have, run
from fmlib.core import category

EXIF_KEYS = ["ImageSize", "Megapixels", "Make", "Model", "LensModel", "ExposureTime", "FNumber", "ISO",
             "FocalLength", "Flash", "DateTimeOriginal", "CreateDate", "GPSPosition", "Software",
             "ColorSpace", "BitDepth", "ColorType", "Orientation", "Artist", "Copyright"]
EXIF_SKIP = {"SourceFile", "ExifToolVersion", "FileName", "Directory", "FileSize", "FileModifyDate",
             "FileAccessDate", "FileInodeChangeDate", "FilePermissions", "FileTypeExtension", "ThumbnailImage"}


def fmt_dur(sec):
    try:
        sec = float(sec)
    except (TypeError, ValueError):
        return ""
    h, r = divmod(int(sec), 3600)
    m, s = divmod(r, 60)
    return "%d:%02d:%02d" % (h, m, s) if h else "%d:%02d" % (m, s)


def _json_of(cmd, timeout):
    code, so, _ = run(cmd, timeout)
    if code != 0:
        return None
    try:
        return json.loads(so)
    except ValueError:
        return {}


def _fps(s):
    fr = s.get("avg_frame_rate") or s.get("r_frame_rate") or "0/1"
    try:
        num, den = fr.split("/")
        return float(num) / float(den) if float(den) else 0
    except ValueError:
        return 0


def _stream_pairs(s):
    t = s.get("codec_type")
    codec = s.get("codec_long_name") or s.get("codec_name") or "?"
    if t == "video":
        fps = _fps(s)
        out = [["Video", "%s · %sx%s%s" % (codec, s.get("width"), s.get("height"), (" · %.3g fps" % fps) if fps else "")]]
        return out + ([["Pixels", s["pix_fmt"]]] if s.get("pix_fmt") else [])
    if t == "audio":
        return [["Audio", "%s · %s Hz · %s ch" % (codec, s.get("sample_rate", "?"), s.get("channels", "?"))]]
    if t == "subtitle":
        return [["Subtitles", "%s (%s)" % (codec, (s.get("tags") or {}).get("language", "?"))]]
    return []


def _media_pairs(p):
    if not have("ffprobe"):
        return []
    d = _json_of(["ffprobe", "-v", "quiet", "-print_format", "json", "-show_format", "-show_streams", p], 15)
    if d is None:
        return []
    f = d.get("format", {})
    pairs = []
    if f.get("format_long_name"):
        pairs.append(["Container", f["format_long_name"]])
    if f.get("duration"):
        pairs.append(["Duration", fmt_dur(f["duration"])])
    if f.get("bit_rate"):
        pairs.append(["Bitrate", "%d kb/s" % (int(f["bit_rate"]) // 1000)])
    for s in d.get("streams", []):
        pairs += _stream_pairs(s)
    for k, v in (f.get("tags") or {}).items():
        if k.lower() in ("title", "artist", "album", "date", "genre", "album_artist", "track", "encoder"):
            pairs.append([k.capitalize(), str(v)])
    return pairs


def _exif_pairs(p):
    if not have("exiftool"):
        return []
    d = _json_of(["exiftool", "-j", p], 15)
    if d is None:
        return []
    d = (d or [{}])[0] if isinstance(d, list) else {}
    pairs = [[k, str(d[k])] for k in EXIF_KEYS if k in d]
    for k, v in d.items():
        if len(pairs) >= 40:
            break
        if k in EXIF_SKIP or k in EXIF_KEYS or isinstance(v, (dict, list)):
            continue
        sv = str(v)
        if len(sv) <= 80 and not sv.startswith("(Binary"):
            pairs.append([k, sv])
    return pairs


def _pil_pairs(p):
    try:
        from PIL import Image, ExifTags
        with Image.open(p) as im:
            pairs = [["Size", "%dx%d" % im.size], ["Format", "%s · %s" % (im.format, im.mode)]]
            for k, v in im.getexif().items():
                if len(str(v)) < 80:
                    pairs.append([ExifTags.TAGS.get(k, str(k)), str(v)])
            return pairs
    except Exception:
        return []


def _pdf_pairs(p):
    if not have("pdfinfo"):
        return []
    code, so, _ = run(["pdfinfo", p], 10)
    if code != 0:
        return []
    out = []
    for line in so.splitlines():
        if ":" in line:
            k, v = line.split(":", 1)
            if v.strip():
                out.append([k.strip(), v.strip()])
    return out


def _archive_pairs(p):
    try:
        if zipfile.is_zipfile(p):
            with zipfile.ZipFile(p) as zf:
                sizes = [i.file_size for i in zf.infolist()]
        elif tarfile.is_tarfile(p):
            with tarfile.open(p, "r:*") as tf:
                sizes = [m.size for m in tf.getmembers()]
        else:
            return []
        return [["Entries", str(len(sizes))], ["Uncompressed", str(sum(sizes))]]
    except Exception:
        return []


META = {"video": _media_pairs, "audio": _media_pairs, "image": lambda p: _exif_pairs(p) or _pil_pairs(p),
        "pdf": _pdf_pairs, "archive": _archive_pairs}


def c_meta(rid, a):
    p = a["path"]
    try:
        st = os.stat(p)
    except OSError:
        return {"pairs": []}
    fn = META.get(category(os.path.basename(p), stat.S_ISDIR(st.st_mode), st.st_mode))
    return {"pairs": (fn(p) if fn else [])[:48]}
