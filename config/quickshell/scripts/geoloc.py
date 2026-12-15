#!/usr/bin/env python3
"""Weather location picker backend: country > state > municipality index (GeoNames) and coordinates (Open-Meteo).

Commands (one JSON line on stdout):
  ensure                 build the local index if missing
  list LANG [CC [A1]]    children of a node (countries, states or municipalities)
  search LANG QUERY      matches across the three levels
  resolve LANG GID       coordinates of a place by GeoNames id
"""
import gettext
import json
import os
import sys
import unicodedata
import urllib.parse
import urllib.request

CACHE = os.path.join(os.environ.get("XDG_CACHE_HOME") or os.path.expanduser("~/.cache"), "quickshell", "geo")
INDEX = os.path.join(CACHE, "index.json")
DUMP = "https://download.geonames.org/export/dump/"
GETTEXT_LANG = {"zh": "zh_CN", "pt": "pt_BR"}
UA = {"User-Agent": "quickshell-weather/1.0"}


def out(obj):
    sys.stdout.write(json.dumps(obj, ensure_ascii=False) + "\n")


def fetch(url, timeout=30):
    with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=timeout) as r:
        return r.read().decode("utf-8")


def rows(text):
    for ln in text.splitlines():
        if ln and not ln.startswith("#"):
            yield ln.split("\t")


def build():
    countries = [[r[0], r[16], r[4]] for r in rows(fetch(DUMP + "countryInfo.txt")) if len(r) > 16]
    a1, a2 = {}, {}
    for r in rows(fetch(DUMP + "admin1CodesASCII.txt")):
        cc, code = r[0].split(".", 1)
        a1.setdefault(cc, []).append([code, r[1], r[2], r[3]])
    for r in rows(fetch(DUMP + "admin2Codes.txt", 60)):
        cc, c1, code = r[0].split(".", 2)
        a2.setdefault(cc + "." + c1, []).append([code, r[1], r[2], r[3]])
    os.makedirs(CACHE, exist_ok=True)
    tmp = INDEX + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump({"v": 1, "countries": countries, "a1": a1, "a2": a2}, f, ensure_ascii=False, separators=(",", ":"))
    os.replace(tmp, INDEX)


def load():
    with open(INDEX, encoding="utf-8") as f:
        return json.load(f)


def fold(s):
    s = unicodedata.normalize("NFKD", s.casefold())
    return "".join(c for c in s if not unicodedata.combining(c))


def country_names(idx, lang):
    try:
        iso = json.load(open("/usr/share/iso-codes/json/iso_3166-1.json", encoding="utf-8"))["3166-1"]
        iso = {c["alpha_2"]: c.get("common_name") or c["name"] for c in iso}
    except (OSError, ValueError, KeyError):
        iso = {}
    tr = gettext.translation("iso_3166-1", "/usr/share/locale", [GETTEXT_LANG.get(lang, lang)], fallback=True)
    names = {}
    for cc, _gid, en in idx["countries"]:
        if iso and cc not in iso and cc != "XK":
            continue
        names[cc] = tr.gettext(iso[cc]) if cc in iso and lang != "en" else en
    return names


def item(level, gid, cc, a1, a2, name, sub, kids, alt=""):
    return {"level": level, "gid": gid, "cc": cc, "a1": a1, "a2": a2, "name": name, "sub": sub, "kids": kids, "alt": alt}


def nodes(idx, lang):
    """Every place as (item, fold keys)."""
    cn = country_names(idx, lang)
    for cc, gid, en in idx["countries"]:
        if cc not in cn:
            continue
        yield item(0, gid, cc, "", "", cn[cc], "", cc in idx["a1"]), {fold(cn[cc]), fold(en)}
    for cc, states in idx["a1"].items():
        for code, name, ascii_, gid in states:
            yield item(1, gid, cc, code, "", name, cn.get(cc, cc), (cc + "." + code) in idx["a2"]), {fold(name), fold(ascii_)}
    names1 = {cc + "." + s[0]: s[1] for cc, st in idx["a1"].items() for s in st}
    for key, munis in idx["a2"].items():
        cc, c1 = key.split(".", 1)
        sub = names1.get(key, c1) + ", " + cn.get(cc, cc)
        for code, name, ascii_, gid in munis:
            yield item(2, gid, cc, c1, code, name, sub, False), {fold(name), fold(ascii_)}


def list_children(idx, lang, cc=None, c1=None):
    cn = country_names(idx, lang)
    if not cc:
        res = [item(0, g, c, "", "", cn[c], "", c in idx["a1"]) for c, g, _ in idx["countries"] if c in cn]
    elif not c1:
        res = [item(1, g, cc, code, "", n, cn.get(cc, cc), (cc + "." + code) in idx["a2"]) for code, n, _, g in idx["a1"].get(cc, [])]
    else:
        st = next((s[1] for s in idx["a1"].get(cc, []) if s[0] == c1), c1)
        res = [item(2, g, cc, c1, code, n, st + ", " + cn.get(cc, cc), False) for code, n, _, g in idx["a2"].get(cc + "." + c1, [])]
    res.sort(key=lambda x: fold(x["name"]))
    return res


def rank(q, keys):
    best = None
    for k in keys:
        if k == q:
            s = 0
        elif k.startswith(q):
            s = 1
        elif (" " + q) in (" " + k) or ("-" + q) in k:
            s = 2
        elif q in k:
            s = 3
        else:
            continue
        best = s if best is None else min(best, s)
    return best


def online(lang, query, by_gid):
    """Open-Meteo search mapped onto index nodes; finds places whose local name differs from GeoNames'."""
    url = "https://geocoding-api.open-meteo.com/v1/search?" + urllib.parse.urlencode({"name": query, "count": 20, "language": lang})
    found = []
    q = fold(query)
    for r in json.loads(fetch(url, 4)).get("results") or []:
        fc = r.get("feature_code", "")
        big = fc.startswith(("PCL", "ADM")) or fc in ("PPLC", "PPLA") or (r.get("population") or 0) >= 5000
        if not big or not fold(r.get("name", "")).startswith(q):
            continue
        if fc.startswith("PCL"):
            ids = [r.get("country_id")]
        elif fc == "ADM1":
            ids = [r.get("admin1_id")]
        else:
            ids = [r.get("admin2_id"), r.get("admin1_id") if fc in ("PPLC", "PPLA") else None]
        hit = next((by_gid[str(i)] for i in ids if i is not None and str(i) in by_gid), None)
        if hit is None and fc.startswith("PPL") and str(r.get("admin1_id")) in by_gid:
            st = by_gid[str(r["admin1_id"])]
            hit = item(2, str(r["id"]), st["cc"], st["a1"], "", r["name"], st["name"] + ", " + st["sub"], False)
        if hit is not None:
            found.append(hit)
    return found


def search(idx, lang, query):
    q = fold(query.strip())
    if len(q) < 2:
        return []
    hits, by_gid = [], {}
    for it, keys in nodes(idx, lang):
        by_gid[it["gid"]] = it
        s = rank(q, keys)
        if s is not None:
            hits.append((s, it["level"], len(it["name"]), fold(it["name"]), it))
    try:
        hits += [(1.5, i, 0, "", it) for i, it in enumerate(online(lang, query.strip(), by_gid))]
    except Exception:
        pass
    hits.sort(key=lambda h: h[:4])
    res, seen = [], set()
    for h in hits:
        if h[4]["gid"] not in seen:
            seen.add(h[4]["gid"])
            res.append(h[4])
    return res[:40]


def resolve(lang, gid):
    url = "https://geocoding-api.open-meteo.com/v1/get?" + urllib.parse.urlencode({"id": gid, "language": lang})
    d = json.loads(fetch(url, 15))
    return {"ok": True, "gid": gid, "lat": round(float(d["latitude"]), 4), "lon": round(float(d["longitude"]), 4)}


def main(argv):
    cmd = argv[1] if len(argv) > 1 else ""
    try:
        if cmd == "ensure":
            if not os.path.exists(INDEX):
                build()
            out({"ok": True})
        elif cmd == "list":
            out({"ok": True, "items": list_children(load(), argv[2], *argv[3:5])})
        elif cmd == "search":
            out({"ok": True, "q": argv[3], "items": search(load(), argv[2], argv[3])})
        elif cmd == "resolve":
            out(resolve(argv[2], argv[3]))
        else:
            out({"ok": False, "error": "usage"})
    except Exception as e:  # reported to the UI, which shows a retry
        out({"ok": False, "error": type(e).__name__ + ": " + str(e)[:200]})


if __name__ == "__main__":
    main(sys.argv)
