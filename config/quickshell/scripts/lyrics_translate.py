#!/usr/bin/env python3
import json
import os
import re
import sys
import threading
import time
from concurrent.futures import ThreadPoolExecutor

GOOGLE = {"zh": "zh-CN"}
MYMEMORY = {"en": "en-GB", "es": "es-MX", "zh": "zh-CN", "hi": "hi-IN", "pt": "pt-BR",
            "fr": "fr-FR", "de": "de-DE", "ja": "ja-JP", "ru": "ru-RU"}
CHUNK = 4500
MM_MAX = 480
PAUSE = 3600
FLAGS = {"google": ("google-blocked", "TooManyRequests"), "mymemory": ("mymemory-quota", "QuotaExceeded")}
SEP = " | "             # kept by Google/MyMemory; a newline would split the context away
EMAIL_FILE = os.path.join(os.environ.get("XDG_DATA_HOME") or os.path.join(os.path.expanduser("~"), ".local", "share"),
                          "qs-music", "mymemory-email")


def mymemory_email():
    try:
        with open(EMAIL_FILE, encoding="utf-8") as f:
            e = f.read().strip()
        return e if re.fullmatch(r"[^@\s]+@[^@\s]+\.[^@\s]+", e) else ""
    except Exception:
        return ""


class EngineError(Exception):
    pass


def translate_items(engine_fn, items):
    uniq = list(dict.fromkeys(it for it in items if it))
    asks = list(dict.fromkeys((p + SEP + c) if p else c for p, c in uniq))
    res = engine_fn(asks)
    out, retry = {}, []
    for p, c in uniq:
        if not p:
            if c in res:
                out[(p, c)] = res[c]
            continue
        r = res.get(p + SEP + c)
        parts = r.split("|") if r is not None else []
        if len(parts) == 2 and parts[1].strip():
            out[(p, c)] = parts[1].strip()
        else:
            retry.append((p, c))
    if retry:
        alone = list(dict.fromkeys(c for _, c in retry))
        try:
            res2 = engine_fn(alone)
        except EngineError:
            res2 = {}
        for p, c in retry:
            if c in res2:
                out[(p, c)] = res2[c]
    return out


def patch_timeouts(seconds=12):
    try:
        import requests
    except Exception:
        return
    orig = requests.get

    def get(*a, **kw):
        kw.setdefault("timeout", seconds)
        return orig(*a, **kw)
    requests.get = get


def chunks(texts):
    cur, size = [], 0
    for t in texts:
        n = len(t) + 1
        if cur and size + n > CHUNK:
            yield cur
            cur, size = [], 0
        cur.append(t)
        size += n
    if cur:
        yield cur


def google(texts, target):
    from deep_translator import GoogleTranslator
    tr = GoogleTranslator(source="auto", target=GOOGLE.get(target, target))
    out, done, err = {}, 0, ""
    for grp in chunks(texts):
        res = None
        try:
            parts = (tr.translate("\n".join(grp)) or "").split("\n")
            if len(parts) == len(grp):
                res = parts
        except Exception as e:
            err = type(e).__name__
            if err == "TooManyRequests":
                raise EngineError(err)
        if res is None:
            res = []
            for t in grp:
                try:
                    res.append(tr.translate(t) or t)
                except Exception as e:
                    err = type(e).__name__
                    if err == "TooManyRequests":
                        raise EngineError(err)
                    res.append(None)
        for t, r in zip(grp, res):
            if r is not None:
                out[t] = r.strip()
                done += 1
    if texts and not done:
        raise EngineError(err or "no translation")
    return out


def _mm_one(t, target, email, stop):
    from deep_translator import MyMemoryTranslator
    if stop.is_set():
        raise EngineError("QuotaExceeded")
    kw = {"email": email} if email else {}
    tr = MyMemoryTranslator(source="en-GB", target=MYMEMORY.get(target, "en-GB"), **kw)
    tr._source = "Autodetect"
    tr._base_url = "https://api.mymemory.translated.net/get"
    try:
        r = (tr.translate(t[:MM_MAX]) or "").strip()
    except Exception as e:
        if type(e).__name__ == "TooManyRequests":
            stop.set()
            raise EngineError("QuotaExceeded")
        raise
    up = r.upper()
    if "MYMEMORY WARNING" in up:
        stop.set()
        raise EngineError("QuotaExceeded")
    if "PLEASE SELECT TWO DISTINCT LANGUAGES" in up:
        return t
    if "INVALID" in up and up == r:
        raise EngineError("InvalidRequest")
    return r


def mymemory(texts, target):
    email, stop = mymemory_email(), threading.Event()
    out, err = {}, ""
    with ThreadPoolExecutor(max_workers=3) as pool:
        futs = {t: pool.submit(_mm_one, t, target, email, stop) for t in texts}
        for t, f in futs.items():
            try:
                out[t] = f.result() or t
            except EngineError as e:
                err = str(e)
            except Exception as e:
                err = type(e).__name__
    if texts and not out:
        raise EngineError(err or "no translation")
    if err == "QuotaExceeded" and len(out) < len(texts):
        raise EngineError(err)
    return out


def load_linecache(path):
    try:
        with open(path, encoding="utf-8") as f:
            d = json.load(f)
        return d if isinstance(d, dict) else {}
    except Exception:
        return {}


def save_linecache(path, new):
    if not path or not new:
        return
    try:
        os.makedirs(os.path.dirname(path), exist_ok=True)
        d = load_linecache(path)
        d.update(new)
        if len(d) > 20000:
            d = dict(list(d.items())[-15000:])
        tmp = "%s.%d.tmp" % (path, os.getpid())
        with open(tmp, "w", encoding="utf-8") as f:
            json.dump(d, f, ensure_ascii=False)
        os.replace(tmp, path)
    except Exception:
        pass


class _Flags:
    def __init__(self, state):
        self.state = state

    def path(self, name):
        return os.path.join(self.state, FLAGS[name][0]) if self.state else ""

    def paused(self, name):
        f = self.path(name)
        return bool(f) and os.path.exists(f) and time.time() - os.path.getmtime(f) < PAUSE

    def set(self, name, on):
        f = self.path(name)
        if not f:
            return
        try:
            if on:
                os.makedirs(self.state, exist_ok=True)
                open(f, "w").close()
            elif os.path.exists(f):
                os.remove(f)
        except Exception:
            pass


def _engine_order(engine, flags, errs):
    order = {"google": ["google"], "mymemory": ["mymemory"]}.get(engine, ["google", "mymemory"])
    if engine != "auto":
        return order
    errs += ["%s:%s" % (n, FLAGS[n][1]) for n in order if flags.paused(n)]
    return [n for n in order if not flags.paused(n)]


def _translate(order, todo, target, flags, errs):
    for name in order:
        try:
            fn = (lambda t: google(t, target)) if name == "google" else (lambda t: mymemory(t, target))
            tmap = translate_items(fn, todo)
            if not tmap:
                raise EngineError("no translation")
            flags.set(name, False)
            return tmap, name
        except EngineError as e:
            errs.append("%s:%s" % (name, e))
            if str(e) == FLAGS[name][1]:
                flags.set(name, True)
        except Exception as e:
            errs.append("%s:%s" % (name, type(e).__name__))
    return None, ""


def _ckey(it):
    return it[0] + "\x1f" + it[1]


def _reply(o):
    print(json.dumps(o, ensure_ascii=False))


def main():
    req = json.load(sys.stdin)
    items = [(str(p or "").strip(), str(c or "").strip()) for p, c in (req.get("items") or [])]
    target = req.get("target") or "en"
    cdir = req.get("linecache") or ""
    cpath = os.path.join(cdir, "lines-%s.json" % re.sub(r"[^A-Za-z-]", "", target)) if cdir else ""
    cache = load_linecache(cpath) if cpath else {}
    out = [cache.get(_ckey(it)) if it[1] else "" for it in items]
    todo = [it for it, o in zip(items, out) if o is None]
    if not todo:
        return _reply({"ok": True, "tr": out, "engine": "cache"})
    try:
        __import__("deep_translator")
        patch_timeouts()
    except Exception:
        return _reply({"ok": False, "error": "deep_translator"})
    flags, errs = _Flags(req.get("state") or ""), []
    tmap, used = _translate(_engine_order(req.get("engine") or "auto", flags, errs), todo, target, flags, errs)
    if tmap is None:
        return _reply({"ok": False, "error": " ".join(errs) or "no translation"})
    out = [o if o is not None else tmap.get(it) for it, o in zip(items, out)]
    save_linecache(cpath, {_ckey(it): t for it, t in tmap.items()})
    _reply({"ok": True, "tr": out, "engine": used})

if __name__ == "__main__":
    try:
        main()
    except Exception as e:
        print(json.dumps({"ok": False, "error": str(e) or type(e).__name__}))
