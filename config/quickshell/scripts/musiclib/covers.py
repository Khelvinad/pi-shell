import hashlib
import os
from musiclib.core import COVER_DIR, FOLDER_COVERS, IMAGE_EXT, mime_ext, sniff_mime


def cache_cover(data, mime=""):
    if not data:
        return ""
    h = hashlib.sha1(data).hexdigest()[:20]
    p = os.path.join(COVER_DIR, h + mime_ext(mime, data))
    if not os.path.exists(p):
        try:
            with open(p + ".tmp", "wb") as f:
                f.write(data)
            os.replace(p + ".tmp", p)
        except Exception:
            return ""
    return p


def folder_cover(path):
    d = os.path.dirname(path)
    try:
        names = os.listdir(d)
    except Exception:
        return ""
    best = ""
    for n in names:
        stem, ext = os.path.splitext(n)
        if ext.lower() in IMAGE_EXT and stem.lower() in FOLDER_COVERS:
            if stem.lower() in ("cover", "folder", "front"):
                return os.path.join(d, n)
            best = best or os.path.join(d, n)
    return best


def read_image(path):
    with open(path, "rb") as f:
        data = f.read()
    if len(data) > 20 * 1024 * 1024:
        raise ValueError("the image is too large")
    return data, sniff_mime(data)


def _img_size(data):
    try:
        import struct
        if data[:8] == b"\x89PNG\r\n\x1a\n":
            w, h = struct.unpack(">II", data[16:24])
            return w, h, 24
        if data[:2] == b"\xff\xd8":
            i = 2
            while i < len(data):
                if data[i] != 0xFF:
                    i += 1
                    continue
                m = data[i + 1]
                if m in (0xC0, 0xC1, 0xC2):
                    h, w = struct.unpack(">HH", data[i + 5:i + 9])
                    return w, h, 24
                ln = struct.unpack(">H", data[i + 2:i + 4])[0]
                i += 2 + ln
    except Exception:
        pass
    return 0, 0, 0
