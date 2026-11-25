#!/usr/bin/env python3
"""M3 Expressive app icons: turns colourful app icons into one-colour glyph masks (fill + outline).

The shell draws them like its own apps (files, music, gallery...): a pal.primary tile with the
glyph in pal.surfaceLowest. Masks are white-on-transparent PNGs, so the shell tints them live and a
palette change never needs a rebuild.

Per icon, in order (first one that works wins, the rest are fallbacks):
  1. symbolic  <icon>-symbolic from the icon theme (hand-drawn monochrome, best quality)
  2. auto      segmentation of the colour icon:
                 plate mode  the icon is a coloured tile/circle with a logo on it -> the logo
                 logo mode   a free-standing logo -> its silhouette, with light/contrasting inner
                             details cut out and gaps where big colour regions meet
  3. glyph     Material Symbol picked from the .desktop Categories (fill/outline via the FILL axis)
  4. letter    first letter of the app name (decided in QML when nothing else exists)
Outline = fill mask minus an eroded copy (Material stroke width); parts thinner than two strokes
stay solid, as in Material's own outlined icons.

Cache: <cache>/index.json + <cache>/<hash>-fill.png / -outline.png. An entry is reused while the
source path, its mtime, and the settings hash stay the same, so a normal run only does new apps.

  m3icons.py --cache DIR --jobs FILE.json [--stroke 2.0] [--symbolic 1] [--workers N] [--force]
  jobs: [{"icon": "/path/x.png", "name": "x", "label": "App", "cats": "Network;WebBrowser;"}]
Prints "progress <done> <total>" lines and "done <n>" at the end.
"""
import argparse, hashlib, json, os, sys, time

VERSION = 4          # bump when the algorithm changes -> everything regenerates
WORK = 256           # analysis resolution
HI = 512             # mask resolution before the final downsample
OUT = 256            # PNG side; the glyph fits the central 20/24 like a Material Symbol

CAT_GLYPHS = [       # first match wins: desktop Category -> Material Symbol name
    ("WebBrowser", "public"), ("TerminalEmulator", "terminal"), ("Email", "mail"),
    ("InstantMessaging", "chat"), ("Chat", "chat"), ("VideoConference", "videocam"),
    ("FileManager", "folder"), ("TextEditor", "edit_note"), ("IDE", "code"),
    ("Development", "code"), ("WordProcessor", "description"), ("Spreadsheet", "table_chart"),
    ("Presentation", "slideshow"), ("Office", "work"), ("Player", "play_circle"),
    ("Music", "music_note"), ("Audio", "graphic_eq"), ("Video", "movie"),
    ("Recorder", "radio_button_checked"), ("Photography", "photo_camera"),
    ("RasterGraphics", "brush"), ("VectorGraphics", "draw"), ("3DGraphics", "deployed_code"),
    ("Graphics", "palette"), ("Game", "sports_esports"), ("Monitor", "monitoring"),
    ("Security", "lock"), ("Settings", "settings"), ("System", "memory"),
    ("Network", "lan"), ("Education", "school"), ("Science", "science"),
    ("Utility", "build"), ("Archiving", "inventory_2"),
]


def log(*a):
    print(*a, file=sys.stderr, flush=True)


_theme = None
def theme():
    global _theme
    if _theme is None:
        try:
            import gi
            gi.require_version("Gtk", "3.0")
            from gi.repository import Gtk
            _theme = Gtk.IconTheme.get_default()
        except Exception:
            _theme = False
    return _theme


def lookup(name, size=256):
    t = theme()
    if not t or not name or os.path.isabs(name):
        return ""
    try:
        info = t.lookup_icon(name, size, 0)
        return info.get_filename() if info else ""
    except Exception:
        return ""


def best_source(path, name):
    """Largest file for the same icon (a 48 px PNG upscaled makes wobbly masks)."""
    big = lookup(name, 512)
    if big and (big.endswith(".svg") or "/512" in big or "/256" in big):
        return big
    base = os.path.splitext(os.path.basename(path))[0]
    for root in ("/usr/share/icons/hicolor", os.path.expanduser("~/.local/share/icons/hicolor")):
        for sz in ("scalable", "512x512", "256x256", "192x192", "128x128"):
            for ext in ("svg", "png"):
                p = os.path.join(root, sz, "apps", base + "." + ext)
                if os.path.isfile(p):
                    return p
    return path


def render(path, size):
    """RGBA float array (straight alpha, 0..1), the icon fitted into size x size."""
    import numpy as np
    if path.endswith(".svg") or path.endswith(".svgz"):
        try:
            import gi, cairo
            gi.require_version("Rsvg", "2.0")
            from gi.repository import Rsvg
            data = open(path, "rb").read()
            if b"context-" in data or b"currentColor" in data:     # Firefox-style symbolic fills
                data = (data.replace(b'"context-fill-opacity"', b'"1"').replace(b'"context-stroke-opacity"', b'"1"')
                        .replace(b'"context-fill"', b'"#000"').replace(b'"context-stroke"', b'"#000"')
                        .replace(b"currentColor", b"#000"))
            h = Rsvg.Handle.new_from_data(data)
            surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, size, size)
            cr = cairo.Context(surf)
            vp = Rsvg.Rectangle(); vp.x = 0; vp.y = 0; vp.width = size; vp.height = size
            h.render_document(cr, vp)
            surf.flush()
            buf = np.frombuffer(surf.get_data(), np.uint8).reshape(size, surf.get_stride() // 4, 4)[:, :size]
            b, g, r, a = [buf[..., i].astype(np.float32) / 255 for i in range(4)]
            safe = np.maximum(a, 1e-4)
            return np.dstack([np.clip(r / safe, 0, 1), np.clip(g / safe, 0, 1), np.clip(b / safe, 0, 1), a])
        except Exception as e:
            log("svg render failed", path, e)
            return None
    from PIL import Image
    im = Image.open(path).convert("RGBA")
    w, h = im.size
    s = size / max(w, h)
    im = im.resize((max(1, round(w * s)), max(1, round(h * s))), Image.LANCZOS)
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    canvas.paste(im, ((size - im.size[0]) // 2, (size - im.size[1]) // 2))
    return np.asarray(canvas, np.float32) / 255


# morphology (numpy only)
def _shift(m, dy, dx, fill):
    import numpy as np
    out = np.full_like(m, fill)
    h, w = m.shape[:2]
    ys, yd = (slice(0, h - dy), slice(dy, h)) if dy >= 0 else (slice(-dy, h), slice(0, h + dy))
    xs, xd = (slice(0, w - dx), slice(dx, w)) if dx >= 0 else (slice(-dx, w), slice(0, w + dx))
    out[yd, xd] = m[ys, xs]
    return out


def dilate(m, r=1):
    """Binary dilation by an octagon of radius r (alternating cross/square steps ~ a disk)."""
    import numpy as np
    for i in range(int(r)):
        o = m.copy()
        o |= _shift(m, 1, 0, False); o |= _shift(m, -1, 0, False)
        o |= _shift(m, 0, 1, False); o |= _shift(m, 0, -1, False)
        if i % 2 == 1:
            o |= _shift(m, 1, 1, False); o |= _shift(m, -1, -1, False)
            o |= _shift(m, 1, -1, False); o |= _shift(m, -1, 1, False)
        m = o
    return m


def erode(m, r=1):
    return ~dilate(~m, r)


def label(mask):
    """Connected components (4-neighbour). Returns (labels with -1 = background, count)."""
    import numpy as np
    h, w = mask.shape
    idx = np.arange(h * w, dtype=np.int64).reshape(h, w)
    big = h * w
    lab = np.where(mask, idx, big)
    while True:
        prev = lab
        n = lab.copy()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            s = _shift(lab, dy, dx, big)
            n = np.minimum(n, np.where(mask, s, big))
        n = np.where(mask, n, big)
        flat = np.append(n.ravel(), big)
        for _ in range(6):          # pointer jumping: follow labels to their roots
            flat = np.minimum(flat, flat[flat])
        lab = flat[:-1].reshape(h, w)
        if np.array_equal(lab, prev):
            break
    roots, inv = np.unique(lab[mask], return_inverse=True)
    out = np.full((h, w), -1, np.int32)
    out[mask] = inv
    return out, len(roots)


def fill_holes(m):
    """Fill enclosed holes (background not connected to the border)."""
    import numpy as np
    bg = ~m
    seed = np.zeros_like(m)
    seed[0, :] = bg[0, :]; seed[-1, :] = bg[-1, :]; seed[:, 0] = bg[:, 0]; seed[:, -1] = bg[:, -1]
    while True:
        n = dilate(seed, 4) & bg
        if np.array_equal(n, seed):
            break
        seed = n
    return ~seed


def drop_small(m, min_px):
    import numpy as np
    lab, n = label(m)
    if n == 0:
        return m
    counts = np.bincount(lab[lab >= 0], minlength=n)
    keep = counts >= min_px
    return m & (lab >= 0) & keep[np.maximum(lab, 0)]


def to_lab(rgb):
    import numpy as np
    c = np.where(rgb <= 0.04045, rgb / 12.92, ((rgb + 0.055) / 1.055) ** 2.4)
    x = (c[..., 0] * 0.4124 + c[..., 1] * 0.3576 + c[..., 2] * 0.1805) / 0.95047
    y = c[..., 0] * 0.2126 + c[..., 1] * 0.7152 + c[..., 2] * 0.0722
    z = (c[..., 0] * 0.0193 + c[..., 1] * 0.1192 + c[..., 2] * 0.9505) / 1.08883
    f = lambda t: np.where(t > 0.008856, np.cbrt(t), 7.787 * t + 16 / 116)
    fx, fy, fz = f(x), f(y), f(z)
    return np.dstack([116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz)])


def delta(lab, ref):
    import numpy as np
    return np.sqrt(((lab - ref) ** 2).sum(-1))


def segment(rgba):
    """Glyph mask (bool, WORK x WORK) and a 0..1 confidence, from a colour icon."""
    import numpy as np
    a = rgba[..., 3]
    S = a > 0.5
    area = int(S.sum())
    if area < WORK * WORK * 0.02:
        return None, 0.0, "empty"
    lab = to_lab(rgba[..., :3])
    # colour edges (max deltaE to right/down/diagonal neighbours)
    g = np.zeros(S.shape, np.float32)
    for dy, dx in ((0, 1), (1, 0), (1, 1), (1, -1)):
        d = delta(lab, _shift(lab, dy, dx, 0.0))
        d = np.where(S & _shift(S, dy, dx, False), d, 0)
        g = np.maximum(g, d); g = np.maximum(g, _shift(d, -dy, -dx, 0.0))
    edges = g > 9.0
    regions_mask = S & ~edges
    lab_r, n = label(regions_mask)
    if n == 0:
        return None, 0.0, "noregions"
    counts = np.bincount(lab_r[lab_r >= 0], minlength=n).astype(np.float64)
    if (edges & S).sum() > 0.45 * area or n > 400:
        return None, 0.0, "photo"          # textured art (game covers): no clean shape to extract
    # region mean colours
    flatlab = lab[lab_r >= 0]; flatid = lab_r[lab_r >= 0]
    mean = np.stack([np.bincount(flatid, flatlab[:, k], minlength=n) for k in range(3)], 1) / np.maximum(counts, 1)[:, None]
    ring = S & ~erode(S, 4)
    ring_n = max(1, int(ring.sum()))
    ring_cov = np.bincount(lab_r[ring & (lab_r >= 0)], minlength=n) / ring_n
    # plate mode: one smooth region hugs the outline; near-identical colours count as the same plate
    p = int(np.argmax(ring_cov))
    plate_ids = np.where((delta(mean[None], mean[p][None])[0] < 14) & (counts > area * 0.002))[0]
    plate = np.isin(lab_r, plate_ids)
    plate_cov = ring_cov[plate_ids].sum()
    plate_area = plate.sum() / area
    ys, xs = np.nonzero(S)
    bh, bw = ys.max() - ys.min() + 1, xs.max() - xs.min() + 1
    solidity = fill_holes(S).sum() / float(bh * bw)
    tile_like = solidity > 0.72 and 0.75 < bw / float(bh) < 1.33
    if tile_like and plate_cov > 0.6 and plate_area > 0.25:
        # glyph = everything inside the plate that isn't plate coloured (edge pixels decided by colour)
        inside = fill_holes(S) & ~dilate(~S, 3)
        far = delta(lab, mean[p]) > 22
        glyph = inside & ~plate & (far | ~edges)
        glyph = erode(dilate(glyph, 1), 1) & inside
        glyph = drop_small(glyph, area * 0.0015)
        ga = glyph.sum() / area
        body_frac = erode(glyph, 3).sum() / max(1, glyph.sum())
        if 0.02 < ga < 0.85 and body_frac > 0.25:
            score = 0.9 if 0.05 < ga < 0.7 else 0.6
            return glyph, score, "plate"
    # logo mode: silhouette; contrasting inner regions become holes, touching colour regions get a gap
    body = int(np.argmax(counts))
    holes = np.zeros_like(S)
    interior = erode(S, 3)
    for i in range(n):
        if i == body or counts[i] < area * 0.003 or counts[i] > area * 0.4:
            continue
        reg = lab_r == i
        if (reg & ~interior).any() and ring_cov[i] > 0.02:
            continue                        # touches the outline: part of the silhouette
        dl = mean[i][0] - mean[body][0]
        de = float(delta(mean[i][None, None], mean[body])[0, 0])
        if (dl > 18 and mean[i][0] > 70) or de > 45:
            holes |= reg
    holes = dilate(holes, 1) & interior
    strong = (g > 28) & interior
    strong = drop_small(strong, max(6, area * 0.0008))
    gaps = dilate(strong, 2)
    glyph = S & ~holes & ~gaps
    glyph = erode(dilate(glyph, 1), 1) & S & ~holes
    glyph = drop_small(glyph, area * 0.002)
    ga = glyph.sum() / area
    cut = 1 - ga
    if ga < 0.2:
        return None, 0.0, "logo-thin"
    if cut < 0.03 and solidity > 0.85:
        return None, 0.0, "blob"            # a plain square/circle says nothing about the app
    score = 0.75 if cut > 0.03 else 0.5     # a plain silhouette (no details) is less recognisable
    return glyph, score, "logo"


def symbolic_mask(rgba):
    import numpy as np
    m = rgba[..., 3] > 0.5
    return (m, 1.0, "symbolic") if m.sum() > WORK * WORK * 0.01 else (None, 0.0, "empty")


def normalise(mask):
    """Crop to the glyph, centre it in the Material live area at HI resolution (soft edges)."""
    import numpy as np
    from PIL import Image, ImageFilter
    ys, xs = np.nonzero(mask)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    crop = mask[y0:y1, x0:x1]
    h, w = crop.shape
    fill_ratio = crop.sum() / float(h * w)
    live = HI * 20 / 24
    if fill_ratio > 0.72:                   # square-ish solid glyphs look bigger: Material keyline
        live = HI * 18 / 24
    s = live / max(h, w)
    im = Image.fromarray((crop * 255).astype(np.uint8)).resize((max(1, round(w * s)), max(1, round(h * s))), Image.BICUBIC)
    im = im.filter(ImageFilter.GaussianBlur(HI / 256))
    canvas = Image.new("L", (HI, HI), 0)
    canvas.paste(im, ((HI - im.size[0]) // 2, (HI - im.size[1]) // 2))
    return np.asarray(canvas, np.float32) / 255 > 0.5


def offset(m, r):
    """Round offset of a mask by r px (r < 0 erodes) via Gaussian blur + threshold. Fast at any
    radius; corners come out rounded, which is what M3 shapes want anyway."""
    import numpy as np
    from PIL import Image, ImageFilter
    if r == 0:
        return m
    sigma = abs(r) / 2.0
    im = Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(sigma))
    b = np.asarray(im, np.float32) / 255
    return b > 0.023 if r > 0 else b > 0.977          # +-2 sigma


def outline(m, stroke_units):
    w = max(1, round(HI * stroke_units / 24))
    inner = offset(m, -w)
    r = max(1, round(w * 0.3))
    inner = dilate(erode(inner, r), r) & inner          # opening: specks would read as noise, stay solid
    return m & ~inner


def save(mask, path):
    import numpy as np
    from PIL import Image
    im = Image.fromarray((mask * 255).astype(np.uint8)).resize((OUT, OUT), Image.BOX)
    white = Image.new("L", (OUT, OUT), 255)
    Image.merge("LA", (white, im)).save(path, optimize=True)


def cat_glyph(cats):
    cl = [c for c in (cats or "").split(";") if c]
    for key, glyph in CAT_GLYPHS:
        if key in cl:
            return glyph
    return ""


def process(job, cache, stroke, use_symbolic, settings_hash):
    src = job.get("icon", "")
    name = job.get("name", "") or os.path.splitext(os.path.basename(src))[0]
    res = {"kind": "none", "glyph": cat_glyph(job.get("cats", "")), "fill": "", "outline": "", "why": ""}
    try:
        if not src or not os.path.isfile(src):
            res["why"] = "nosrc"
            res["kind"] = "glyph" if res["glyph"] else "none"
            return src, res
        key = hashlib.sha1(f"{src}|{os.path.getmtime(src)}|{settings_hash}".encode()).hexdigest()[:16]
        fpath = os.path.join(cache, key + "-fill.png")
        opath = os.path.join(cache, key + "-outline.png")
        mask, score, why = None, 0.0, ""
        sym = lookup(name + "-symbolic") if use_symbolic else ""
        if sym:
            r = render(sym, WORK)
            if r is not None:
                mask, score, why = symbolic_mask(r)
        if mask is None:
            r = render(best_source(src, name), WORK)
            if r is not None:
                mask, score, why = segment(r)
        res["why"] = why
        if mask is None or score < 0.45:
            res["kind"] = "glyph" if res["glyph"] else "none"
            return src, res
        m = normalise(mask)
        save(m, fpath)
        save(outline(m, stroke), opath)
        res.update(kind="symbolic" if why == "symbolic" else "auto", fill=fpath, outline=opath, score=score)
    except Exception as e:
        res["why"] = "error: %s" % e
        res["kind"] = "glyph" if res["glyph"] else "none"
    return src, res


def _worker(args):
    return process(*args)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--cache", required=True)
    ap.add_argument("--jobs", required=True)
    ap.add_argument("--stroke", type=float, default=2.0)
    ap.add_argument("--symbolic", type=int, default=1)
    ap.add_argument("--workers", type=int, default=max(1, min(4, (os.cpu_count() or 2) // 2)))
    ap.add_argument("--force", action="store_true")
    a = ap.parse_args()
    try:
        import numpy, PIL  # noqa: F401
    except ImportError as e:
        print("error missing dependency: %s (install python-numpy python-pillow)" % e.name, flush=True)
        sys.exit(2)
    os.makedirs(a.cache, exist_ok=True)
    settings_hash = hashlib.sha1(f"{VERSION}|{a.stroke}|{a.symbolic}".encode()).hexdigest()[:8]
    idx_path = os.path.join(a.cache, "index.json")
    try:
        index = json.load(open(idx_path))
        if index.get("settings") != settings_hash:
            index = {}
    except Exception:
        index = {}
    entries = {} if a.force else index.get("icons", {})
    jobs = json.load(sys.stdin if a.jobs == "-" else open(a.jobs))
    todo, seen = [], set()
    for j in jobs:
        src = j.get("icon", "")
        if not src or src in seen:
            continue
        seen.add(src)
        e = entries.get(src)
        try:
            mt = os.path.getmtime(src)
        except OSError:
            mt = -1
        if e and e.get("mtime") == mt and (e["kind"] not in ("auto", "symbolic") or os.path.isfile(e.get("fill", ""))):
            continue
        todo.append(j)
    total = len(todo)
    print("progress 0 %d" % total, flush=True)
    t0 = time.time()
    results = []
    args = [(j, a.cache, a.stroke, bool(a.symbolic), settings_hash) for j in todo]
    if total > 3 and a.workers > 1:
        from multiprocessing import Pool
        with Pool(a.workers) as pool:
            for k, r in enumerate(pool.imap_unordered(_worker, args), 1):
                results.append(r)
                print("progress %d %d" % (k, total), flush=True)
    else:
        for k, ar in enumerate(args, 1):
            results.append(process(*ar))
            print("progress %d %d" % (k, total), flush=True)
    for src, res in results:
        try:
            res["mtime"] = os.path.getmtime(src)
        except OSError:
            res["mtime"] = -1
        entries[src] = res
    # drop files no entry points at any more
    live = {os.path.basename(e.get(k, "")) for e in entries.values() for k in ("fill", "outline")}
    for f in os.listdir(a.cache):
        if f.endswith(".png") and f not in live:
            try: os.remove(os.path.join(a.cache, f))
            except OSError: pass
    tmp = idx_path + ".tmp"
    json.dump({"version": VERSION, "settings": settings_hash, "icons": entries}, open(tmp, "w"))
    os.replace(tmp, idx_path)
    log("m3icons: %d generated in %.1fs" % (total, time.time() - t0))
    print("done %d" % total, flush=True)


if __name__ == "__main__":
    main()
