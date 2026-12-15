#!/usr/bin/env python3
# Font store backend: search pacman + AUR for text fonts, install them, list their families
import json
import os
import re
import subprocess
import sys
import urllib.parse
import urllib.request

AUR_RPC = "https://aur.archlinux.org/rpc/v5/search/"
FONT_EXT = (".ttf", ".otf", ".ttc", ".otc")
FONTISH = re.compile(r"(^|-)(ttf|otf|woff2?|fonts?|typefaces?)(-|$)", re.I)
NOT_TEXT = re.compile(
    r"icon|emoji|symbol|awesome|glyph|dingbat|wingding|cursor|braille|math|music|smufl|"
    r"weather|powerline|bitmap|console|pcf|bdf|psf|barcode|xorg|texlive|ghostscript", re.I)
TOOL_NAME = re.compile(
    r"^(fontforge|fonttools|fontconfig|freetype|python-|perl-|ruby-|nodejs-|lib|haskell-|rust-|go-|lua-|r-)|"
    r"font-?(manager|viewer|forge|tools?|config|utils?|finder|downloader|patcher|selector|cache)", re.I)
MAX_RESULTS = 80


def is_text_font(name, desc):
    if not FONTISH.search(name) or TOOL_NAME.search(name):
        return False
    return not NOT_TEXT.search(name) and not NOT_TEXT.search(desc or "")


def run(cmd):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=30).stdout
    except (OSError, subprocess.SubprocessError):
        return ""


def installed_set():
    return set(run(["pacman", "-Qq"]).split())


def search_repo(query):
    pat = re.escape(query) if query else r"^(ttf|otf)-|-fonts?$"
    out, items, cur = run(["pacman", "-Ss", "--", pat]).splitlines(), [], None
    head = re.compile(r"^(\S+)/(\S+) (\S+)")
    for line in out:
        m = head.match(line)
        if m:
            cur = {"repo": m.group(1), "name": m.group(2), "version": m.group(3), "desc": "", "votes": 0}
            items.append(cur)
        elif cur is not None:
            cur["desc"] = line.strip()
    return items


def aur_query(term):
    url = AUR_RPC + urllib.parse.quote(term, safe="") + "?by=name"
    req = urllib.request.Request(url, headers={"User-Agent": "quickshell-fontstore"})
    with urllib.request.urlopen(req, timeout=10) as r:
        return json.load(r)


def search_aur(query):
    if len(query) < 2:
        return [], ""
    results, seen, err = [], set(), ""
    for term in (query, "ttf-" + query, "otf-" + query, query + "-font"):
        try:
            d = aur_query(term)
        except Exception as e:
            err = str(e)
            continue
        if d.get("type") == "error":
            err = d.get("error", "")
            continue
        for r in d.get("results", []):
            if r["Name"] not in seen:
                seen.add(r["Name"])
                results.append({"repo": "aur", "name": r["Name"], "version": r.get("Version", ""),
                                "desc": r.get("Description") or "", "votes": r.get("NumVotes", 0),
                                "outdated": bool(r.get("OutOfDate"))})
        if len(results) >= 400:
            break
    return results, ("" if results else err)


def rank(item, q):
    n = item["name"].lower()
    score = 0 if q and n.split("-", 1)[-1].startswith(q) else (1 if q and q in n else 2)
    return (score, 0 if item["installed"] else 1, 1 if item["repo"] == "aur" else 0, -item["votes"], n)


def cmd_search(query, source):
    q = query.strip().lower()
    items, aur_err = [], ""
    if source in ("all", "repo"):
        items += search_repo(q)
    if source in ("all", "aur"):
        aur, aur_err = search_aur(q)
        items += aur
    inst = installed_set()
    out = [dict(i, installed=i["name"] in inst) for i in items if is_text_font(i["name"], i["desc"])]
    out.sort(key=lambda i: rank(i, q))
    print(json.dumps({"query": query, "source": source, "results": out[:MAX_RESULTS],
                      "total": len(out), "aurError": aur_err}))


def query_file(path):
    fmt = "%{family[0]}\t%{style[0]}\t%{lang}\t%{color}\t%{spacing}\n"
    rows = []
    for line in run(["fc-query", "-f", fmt, path]).splitlines():
        p = line.split("\t")
        if len(p) >= 5 and p[0]:
            rows.append({"family": p[0], "style": p[1], "langs": p[2].split("|"),
                         "color": p[3] == "True", "mono": p[4] == "100"})
    return rows


def families_of(pkg):
    files = [f for f in run(["pacman", "-Qlq", pkg]).splitlines() if f.lower().endswith(FONT_EXT)]
    fams, rejected = {}, set()
    for f in files:
        for r in query_file(f):
            if r["color"] or "en" not in r["langs"]:
                rejected.add(r["family"])
                continue
            e = fams.setdefault(r["family"], {"family": r["family"], "files": [], "styles": [], "mono": r["mono"]})
            if f not in e["files"]:
                e["files"].append(f)
            if r["style"] and r["style"] not in e["styles"]:
                e["styles"].append(r["style"])
    out = sorted(fams.values(), key=lambda e: e["family"].lower())
    return out, sorted(rejected - set(fams))


def cmd_families(pkg):
    fams, rejected = families_of(pkg)
    print(json.dumps({"pkg": pkg, "families": fams, "rejected": rejected}))


def install_cmd(repo, pkg):
    if repo == "aur":
        helper = "yay" if run(["which", "yay"]).strip() else "paru"
        base = [helper, "-S", "--needed", "--noconfirm", "--sudo", "pkexec"]
        if helper == "yay":
            base += ["--answerclean", "None", "--answerdiff", "None", "--answeredit", "None"]
        else:
            base += ["--skipreview"]
        return base + [pkg]
    return ["pkexec", "pacman", "-S", "--needed", "--noconfirm", pkg]


ANSI = re.compile(r"\x1b\[[0-9;]*[A-Za-z]")
LOG_FILE = os.path.expanduser("~/.cache/quickshell/fontstore.log")
PKEXEC_CODES = {126: "authentication cancelled", 127: "not authorized"}


def stream(cmd):
    os.makedirs(os.path.dirname(LOG_FILE), exist_ok=True)
    last = ""
    with open(LOG_FILE, "w") as log:
        log.write("$ " + " ".join(cmd) + "\n")
        try:
            p = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL,
                                 text=True, bufsize=1, env=dict(os.environ, LC_ALL="C"))
        except OSError as e:
            log.write(str(e) + "\n")
            return 127, str(e)
        for line in p.stdout:
            line = ANSI.sub("", line).strip()
            if line:
                log.write(line + "\n")
                last = line
                print("LOG " + line[:200], flush=True)
        code = p.wait()
        log.write("exit %d\n" % code)
    if cmd[0] == "pkexec" and code in PKEXEC_CODES:
        last = PKEXEC_CODES[code]
    return code, last


def valid(pkg):
    return re.fullmatch(r"[A-Za-z0-9@._+-]+", pkg) is not None


def cmd_install(repo, pkg):
    if not valid(pkg):
        print("RESULT " + json.dumps({"ok": False, "pkg": pkg, "error": "bad name"}))
        return
    code, last = stream(install_cmd(repo, pkg))
    ok = code == 0 and pkg in installed_set()
    fams, rejected = families_of(pkg) if ok else ([], [])
    print("RESULT " + json.dumps({"ok": ok, "pkg": pkg, "code": code, "error": "" if ok else last,
                                  "families": fams, "rejected": rejected}))


def cmd_remove(pkg):
    if not valid(pkg):
        return
    code, last = stream(["pkexec", "pacman", "-Rns", "--noconfirm", pkg])
    ok = code == 0 and pkg not in installed_set()
    print("RESULT " + json.dumps({"ok": ok, "pkg": pkg, "code": code, "error": "" if ok else last}))


def main(argv):
    if len(argv) >= 2 and argv[0] == "search":
        cmd_search(argv[1], argv[2] if len(argv) > 2 else "all")
    elif len(argv) == 2 and argv[0] == "families":
        cmd_families(argv[1])
    elif len(argv) == 3 and argv[0] == "install":
        cmd_install(argv[1], argv[2])
    elif len(argv) == 2 and argv[0] == "remove":
        cmd_remove(argv[1])
    else:
        print("usage: fontstore.py search <q> [all|repo|aur] | families <pkg> | install <repo> <pkg> | remove <pkg>",
              file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
