#!/usr/bin/env python3
# Kitty font: validate the chosen text font, write ~/.config/kitty/font.conf, live-reload kitty
import glob
import json
import os
import re
import subprocess
import sys

KITTY_DIR = os.path.expanduser("~/.config/kitty")
FONT_CONF = os.path.join(KITTY_DIR, "font.conf")
KITTY_CONF = os.path.join(KITTY_DIR, "kitty.conf")
DEFAULT_SIZE = 11.0


def run(cmd):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=20).stdout
    except (OSError, subprocess.SubprocessError):
        return ""


def mono_families():
    fams = set()
    for spacing in (":spacing=mono", ":spacing=dual"):
        fams |= set(run(["fc-list", spacing, "-f", "%{family[0]}\n"]).splitlines())
    return fams & set(text_families())


def text_families():
    fams = set()
    for line in run(["fc-list", "-f", "%{family[0]}\t%{lang}\t%{color}\n"]).splitlines():
        p = line.split("\t")
        if len(p) == 3 and p[0] and p[2] != "True" and "en" in p[1].split("|"):
            fams.add(p[0])
    return sorted(fams, key=str.lower)


def current():
    fam, size = "", DEFAULT_SIZE
    try:
        with open(FONT_CONF) as f:
            for line in f:
                m = re.match(r"\s*font_family\s+(.+?)\s*$", line)
                if m:
                    fam = re.sub(r'^family="(.*)"$', r"\1", m.group(1))
                m = re.match(r"\s*font_size\s+([0-9.]+)", line)
                if m:
                    size = float(m.group(1))
    except OSError:
        pass
    return fam, size


def ensure_include():
    try:
        with open(KITTY_CONF) as f:
            text = f.read()
    except OSError:
        text = ""
    if re.search(r"^\s*include\s+font\.conf\s*$", text, re.M):
        return
    with open(KITTY_CONF, "a") as f:
        f.write(("" if text.endswith("\n") or not text else "\n") + "\ninclude font.conf\n")


def write_conf(family, size):
    lines = ["# Written by quickshell (Settings → Type → Terminal font)\n"]
    if family:
        lines.append('font_family family="%s"\n' % family.replace('"', ""))
    lines.append("font_size %g\n" % size)
    tmp = FONT_CONF + ".tmp"
    with open(tmp, "w") as f:
        f.writelines(lines)
    os.replace(tmp, FONT_CONF)


def reload_kitty():
    n = 0
    for sock in glob.glob(os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), "kitty-socket-quickshell*")):
        r = subprocess.run(["kitty", "@", "--to", "unix:" + sock, "load-config"],
                           capture_output=True, timeout=10)
        n += r.returncode == 0
    return n


def main(argv):
    if argv[:1] == ["list"]:
        fam, size = current()
        print(json.dumps({"family": fam, "size": size, "mono": sorted(mono_families(), key=str.lower)}))
        return 0
    if len(argv) == 3 and argv[0] == "set":
        family, size = argv[1].strip(), max(6.0, min(32.0, float(argv[2])))
        if family and family not in mono_families():
            print(json.dumps({"ok": False, "error": "kitty only uses monospace fonts"}))
            return 1
        os.makedirs(KITTY_DIR, exist_ok=True)
        write_conf(family, size)
        ensure_include()
        print(json.dumps({"ok": True, "family": family, "size": size, "reloaded": reload_kitty()}))
        return 0
    print("usage: termfont.py list | set <family|''> <size>", file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
