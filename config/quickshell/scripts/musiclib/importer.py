import os
import shutil
import subprocess
from musiclib.core import AUDIO_EXT, emit, log, music_dir
from musiclib.covers import folder_cover
from musiclib.library import _lib, _lib_lock, load_prefs, refresh_track, save_lib, save_prefs, sidecar_lrc, walk_audio


def same_file(a, b):
    try:
        if os.path.getsize(a) != os.path.getsize(b):
            return False
        with open(a, "rb") as fa, open(b, "rb") as fb:
            while True:
                x, y = fa.read(1 << 20), fb.read(1 << 20)
                if x != y:
                    return False
                if not x:
                    return True
    except Exception:
        return False


def _collect(paths):
    files, bad = [], 0
    for p in paths:
        p = os.path.expanduser(p)
        if os.path.isdir(p):
            files.extend((f, os.path.dirname(os.path.abspath(p))) for f in walk_audio([p]))
        elif os.path.isfile(p) and os.path.splitext(p)[1].lower() in AUDIO_EXT:
            files.append((p, os.path.dirname(os.path.abspath(p))))
        else:
            bad += 1
    return files, bad


def _free_name(dst):
    b, x = os.path.splitext(dst)
    k = 2
    while os.path.exists("%s-%d%s" % (b, k, x)):
        k += 1
    return "%s-%d%s" % (b, k, x)


class _Import:
    def __init__(self, prefs, bad):
        self.dest = (prefs.get("libDirs") or [music_dir()])[0]
        self.add, self.dup, self.bad = 0, 0, bad
        self.newpaths = []
        self.extra = list(prefs.get("extraFiles") or [])
        self.excluded = set(prefs.get("excluded") or [])
        self.roots = [os.path.abspath(os.path.expanduser(r)) for r in prefs.get("libDirs") or []]
        self.by_size = {}
        with _lib_lock:
            for lp, tr in _lib.items():
                self.by_size.setdefault(tr.get("sz"), []).append(lp)

    def inside(self, absf):
        return any(absf == r or absf.startswith(r + os.sep) for r in self.roots)

    def register(self, absf, inside):
        self.excluded.discard(absf)
        known = absf in _lib
        if not inside and absf not in self.extra:
            self.extra.append(absf)
        if known:
            self.dup += 1
        else:
            self.newpaths.append(absf)
            self.add += 1

    def _known_copy(self, absf, fsz):
        return any(same_file(absf, lp) for lp in self.by_size.get(fsz, []) if os.path.exists(lp))

    def _target(self, absf, base):
        dst = os.path.join(self.dest, os.path.relpath(absf, base))
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        if not os.path.exists(dst):
            return dst
        if same_file(absf, dst):
            self.excluded.discard(dst)
            return None
        return _free_name(dst)

    def copy_in(self, absf, base):
        try:
            fsz = os.path.getsize(absf)
        except OSError:
            self.bad += 1
            return
        dst = None if self._known_copy(absf, fsz) else self._target(absf, base)
        if dst is None:
            self.dup += 1
            return
        try:
            _copy_with_extras(absf, dst)
            self.newpaths.append(dst)
            self.by_size.setdefault(fsz, []).append(dst)
            self.add += 1
        except Exception as e:
            log("couldn't copy", absf, e)
            self.bad += 1

    def tracks(self):
        out = []
        for p in self.newpaths:
            try:
                out.append(refresh_track(p))
            except Exception as e:
                log("couldn't read", p, e)
        return out


def _copy_with_extras(src, dst):
    shutil.copy2(src, dst)
    lrc = sidecar_lrc(src)
    if lrc:
        shutil.copy2(lrc, os.path.splitext(dst)[0] + ".lrc")
    fc = folder_cover(src)
    if fc and not folder_cover(dst):
        shutil.copy2(fc, os.path.join(os.path.dirname(dst), os.path.basename(fc)))


def do_import(rid, paths, mode):
    prefs = load_prefs()
    files, bad = _collect(paths)
    imp = _Import(prefs, bad)
    for i, (f, base) in enumerate(files):
        emit({"event": "import", "id": rid, "done": i, "total": len(files), "cur": os.path.basename(f)})
        absf = os.path.abspath(f)
        inside = imp.inside(absf)
        if mode == "add" or inside:
            imp.register(absf, inside)
        else:
            imp.copy_in(absf, base)
    save_prefs({"extraFiles": imp.extra, "excluded": sorted(imp.excluded)})
    tracks = imp.tracks()
    if tracks:
        save_lib()
    return {"add": imp.add, "dup": imp.dup, "bad": imp.bad, "tracks": tracks, "dest": imp.dest}

PICK_SCRIPT = r'''
T="$1"; KIND="$2"; NL=$'\n'
if [ "$KIND" = image ]; then
  PAT=""; for e in jpg jpeg png webp; do PAT="$PAT *.$e *.${e^^}"; done; PAT="${PAT# }"; MULTI=""
elif [ "$KIND" = lrc ]; then
  PAT="*.lrc *.LRC *.txt *.TXT"; MULTI=""
elif [ "$KIND" = dir ]; then
  PAT=""
else
  PAT=""; for e in mp3 flac m4a mp4 aac ogg oga opus wav aif aiff wma ape wv; do PAT="$PAT *.$e *.${e^^}"; done; PAT="${PAT# }"; MULTI=1
fi
if command -v zenity >/dev/null 2>&1; then
  if [ "$KIND" = dir ]; then
    zenity --file-selection --directory --title="$T" --filename="$HOME/" 2>/dev/null || echo "::CANCEL"
  else
    zenity --file-selection ${MULTI:+--multiple} --separator="$NL" --title="$T" --filename="$HOME/" --file-filter="$T | $PAT" 2>/dev/null || echo "::CANCEL"
  fi
elif command -v kdialog >/dev/null 2>&1; then
  if [ "$KIND" = dir ]; then
    kdialog --title "$T" --getexistingdirectory "$HOME" 2>/dev/null || echo "::CANCEL"
  else
    kdialog --title "$T" --getopenfilename "$HOME" "$PAT|$T" ${MULTI:+--multiple --separate-output} 2>/dev/null || echo "::CANCEL"
  fi
elif command -v yad >/dev/null 2>&1; then
  if [ "$KIND" = dir ]; then
    yad --file --directory --title="$T" 2>/dev/null || echo "::CANCEL"
  else
    yad --file ${MULTI:+--multiple} --separator="$NL" --title="$T" --file-filter="$T | $PAT" 2>/dev/null || echo "::CANCEL"
  fi
else
  echo "::NOPICKER"
fi
'''


def pick(title, kind):
    r = subprocess.run(["bash", "-c", PICK_SCRIPT, "qs-music-pick", title, kind], capture_output=True, text=True)
    out = [l for l in r.stdout.splitlines() if l.strip()]
    if "::NOPICKER" in out:
        return {"status": "nopicker", "paths": []}
    if "::CANCEL" in out or not out:
        return {"status": "cancel", "paths": []}
    return {"status": "ok", "paths": out}


def trash(path):
    for cmd in (["gio", "trash", "--", path], ["trash-put", "--", path]):
        if shutil.which(cmd[0]):
            if subprocess.run(cmd, capture_output=True).returncode == 0:
                return "trash"
    os.remove(path)
    return "rm"
