#!/usr/bin/env python3
"""Country holidays for the calendar bulge (frame/Cx*). Prints one JSON line.

  holidays.py CC LANG [force]   CC = ISO 3166-1 alpha-2, or "auto" to locate by IP (timezone as last resort)

Source: Google's public holiday calendars (ICS, names localized when Google has them). The ".official" variant
holds the days off: its most common description = national holiday, any other = regional one. Days that are only in
the full calendar are observances (commemorations). Fallback: Nager.Date (public holidays only).
Cached per country + language for 7 days in ~/.cache/quickshell/holidays/; a failed refresh keeps the old cache.

Output: {ok, cc, name, src, fetched, items: [{y, m (0-based), d, n, k: public|regional|observance, note}]}
"""
import collections
import gettext
import json
import os
import re
import sys
import time
import urllib.request

CACHE = os.path.join(os.environ.get("XDG_CACHE_HOME") or os.path.expanduser("~/.cache"), "quickshell", "holidays")
TTL = 7 * 86400
AUTO_TTL = 12 * 3600
UA = {"User-Agent": "quickshell-calendar/1.0"}
GLANG = {"zh": "zh-CN", "pt": "pt-BR"}
GETTEXT_LANG = {"zh": "zh_CN", "pt": "pt_BR"}
# Legacy Google calendar ids (others use the lowercase ISO code); verified 2026-11-16
LEGACY = {
    "AT": "austrian", "AU": "australian", "BG": "bulgarian", "BR": "brazilian", "CA": "canadian", "CN": "china",
    "CZ": "czech", "DE": "german", "DK": "danish", "ES": "spain", "FI": "finnish", "FR": "french", "GB": "uk",
    "GR": "greek", "HK": "hong_kong", "HR": "croatian", "HU": "hungarian", "ID": "indonesian", "IE": "irish",
    "IN": "indian", "IT": "italian", "JP": "japanese", "KR": "south_korea", "LT": "lithuanian", "LV": "latvian",
    "MX": "mexican", "MY": "malaysia", "NL": "dutch", "NO": "norwegian", "NZ": "new_zealand", "PH": "philippines",
    "PL": "polish", "PT": "portuguese", "RO": "romanian", "RU": "russian", "SA": "saudiarabian", "SE": "swedish",
    "SG": "singapore", "SI": "slovenian", "SK": "slovak", "TR": "turkish", "TW": "taiwan", "UA": "ukrainian",
    "US": "usa", "VN": "vietnamese", "ZA": "sa", "IL": "jewish",
}


def out(obj):
    sys.stdout.write(json.dumps(obj, ensure_ascii=False, separators=(",", ":")) + "\n")


def fetch(url, timeout=20):
    with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=timeout) as r:
        return r.read().decode("utf-8")


def read_json(path):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return None


def write_json(path, obj):
    os.makedirs(CACHE, exist_ok=True)
    tmp = path + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(obj, f, ensure_ascii=False, separators=(",", ":"))
    os.replace(tmp, path)


def tz_country():
    try:
        tz = os.path.realpath("/etc/localtime").split("/zoneinfo/", 1)[1]
        with open("/usr/share/zoneinfo/zone1970.tab", encoding="utf-8") as f:
            for ln in f:
                p = ln.rstrip("\n").split("\t")
                if len(p) > 2 and p[2] == tz:
                    return p[0].split(",")[0]
    except (OSError, IndexError):
        pass
    return ""


def auto_country():
    path = os.path.join(CACHE, "auto-cc.json")
    c = read_json(path)
    if c and time.time() - c.get("t", 0) < AUTO_TTL and re.fullmatch(r"[A-Z]{2}", c.get("cc", "")):
        return c["cc"]
    cc = ""
    for url in ("https://ipinfo.io/country", "http://ip-api.com/line/?fields=countryCode"):
        try:
            v = fetch(url, 6).strip().upper()
            if re.fullmatch(r"[A-Z]{2}", v):
                cc = v
                break
        except Exception:
            continue
    if cc:
        write_json(path, {"cc": cc, "t": time.time()})
        return cc
    return (c or {}).get("cc") or tz_country()


def country_name(cc, lang):
    try:
        iso = json.load(open("/usr/share/iso-codes/json/iso_3166-1.json", encoding="utf-8"))["3166-1"]
        row = next((r for r in iso if r["alpha_2"] == cc), None)
    except (OSError, ValueError, KeyError):
        row = None
    if not row:
        return cc
    en = row.get("common_name") or row["name"]
    if lang == "en":
        return en
    tr = gettext.translation("iso_3166-1", "/usr/share/locale", [GETTEXT_LANG.get(lang, lang)], fallback=True)
    return tr.gettext(en)


def ics_events(text):
    text = re.sub(r"\r?\n[ \t]", "", text)
    evs = []
    for block in text.split("BEGIN:VEVENT")[1:]:
        f = {}
        for ln in block.split("END:VEVENT")[0].splitlines():
            if ":" not in ln:
                continue
            k, v = ln.split(":", 1)
            f[k.split(";")[0]] = v
        ds = f.get("DTSTART", "")
        if not re.fullmatch(r"\d{8}", ds[:8]) or not f.get("SUMMARY"):
            continue
        unesc = lambda s: s.replace("\\,", ",").replace("\\;", ";").replace("\\n", "\n").replace("\\\\", "\\").strip()
        evs.append((int(ds[:4]), int(ds[4:6]) - 1, int(ds[6:8]), unesc(f["SUMMARY"]), unesc(f.get("DESCRIPTION", "")).split("\n")[0]))
    return evs


def google(cc, lang):
    slug = LEGACY.get(cc, cc.lower())
    base = "https://calendar.google.com/calendar/ical/%s.%s%s%%23holiday%%40group.v.calendar.google.com/public/basic.ics"
    gl = GLANG.get(lang, lang)
    full = ics_events(fetch(base % (gl, slug, "")))
    if not full:
        raise ValueError("empty")
    try:
        off = ics_events(fetch(base % (gl, slug, ".official")))
    except Exception:
        off = []
    main = collections.Counter(e[4] for e in off).most_common(1)
    main = main[0][0] if main else None
    offmap = {(e[0], e[1], e[2], e[3]): e[4] for e in off}
    items, seen = [], set()
    for y, m, d, n, desc in sorted(full):
        if (y, m, d, n) in seen:
            continue
        seen.add((y, m, d, n))
        if (y, m, d, n) in offmap:
            od = offmap[(y, m, d, n)]
            k, note = ("public", "") if od == main else ("regional", od)
        elif off:
            k, note = "observance", ""
        else:   # no official calendar to compare with: trust the English description words, else call it a holiday
            low = desc.lower()
            k = "observance" if "observance" in low else "regional" if " in " in low else "public"
            note = desc if k == "regional" else ""
        items.append({"y": y, "m": m, "d": d, "n": n, "k": k, "note": note})
    return items


# Nager.Date fallback

def nager(cc, lang):
    y0 = time.localtime().tm_year
    items = []
    for y in range(y0 - 1, y0 + 3):
        for h in json.loads(fetch("https://date.nager.at/api/v3/PublicHolidays/%d/%s" % (y, cc))):
            yy, mm, dd = (int(x) for x in h["date"].split("-"))
            types = h.get("types") or []
            k = "public" if "Public" in types else "observance"
            note = ""
            if k == "public" and not h.get("global", True):
                k = "regional"
                note = ", ".join(c.split("-", 1)[-1] for c in (h.get("counties") or []))
            items.append({"y": yy, "m": mm - 1, "d": dd, "n": h["name"] if lang == "en" else h.get("localName") or h["name"], "k": k, "note": note})
    if not items:
        raise ValueError("empty")
    return items


def main():
    if len(sys.argv) < 3:
        out({"ok": False, "err": "usage"})
        return
    want, lang = sys.argv[1].strip().upper(), sys.argv[2].strip() or "en"
    force = len(sys.argv) > 3 and sys.argv[3] == "force"
    mode = "auto" if want == "AUTO" else "manual"
    cc = auto_country() if mode == "auto" else want
    if not re.fullmatch(r"[A-Z]{2}", cc or ""):
        out({"ok": False, "err": "nocountry", "mode": mode})
        return
    path = os.path.join(CACHE, "%s-%s.json" % (cc, lang))
    cached = read_json(path)
    if cached and not force and time.time() - cached.get("fetched", 0) < TTL:
        cached.update({"ok": True, "mode": mode, "cached": True})
        out(cached)
        return
    res, src = None, ""
    for name, fn in (("google", google), ("nager", nager)):
        try:
            res, src = fn(cc, lang), name
            break
        except Exception:
            continue
    if res is None:
        if cached:
            cached.update({"ok": True, "mode": mode, "cached": True, "stale": True})
            out(cached)
        else:
            out({"ok": False, "err": "fetch", "cc": cc, "name": country_name(cc, lang), "mode": mode})
        return
    data = {"cc": cc, "name": country_name(cc, lang), "src": src, "fetched": int(time.time()), "items": res}
    write_json(path, data)
    data.update({"ok": True, "mode": mode})
    out(data)


if __name__ == "__main__":
    main()
