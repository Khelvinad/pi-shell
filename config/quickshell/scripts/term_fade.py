#!/usr/bin/env python3
# Fades terminals to colors-kitty.conf (sole writer, detached, newer runs take over). Usage: [ms]
import fcntl, glob, json, os, subprocess, sys, time

H = os.path.expanduser('~/.cache/wal')
CONF = os.path.join(H, 'colors-kitty.conf')
SHOWN = os.path.join(H, 'term-shown.json')
GEN = os.path.join(H, 'term-fade.gen')
LOCK = os.path.join(H, 'term-fade.lock')
KEYS = ['background', 'foreground', 'cursor'] + ['color%d' % i for i in range(16)]
ms = int(sys.argv[1]) if len(sys.argv) > 1 and sys.argv[1].isdigit() else 350


def read_conf():
    out = {}
    try:
        for line in open(CONF):
            p = line.split()
            if len(p) >= 2 and p[1].startswith('#') and len(p[1]) == 7:
                out[p[0]] = p[1].lower()
    except Exception:
        pass
    return out


def read_shown():
    try:
        d = json.load(open(SHOWN))
        return d if all(isinstance(d.get(k), str) for k in KEYS) else None
    except Exception:
        return None


def put(path, text):
    tmp = path + '.tmp%d' % os.getpid()
    with open(tmp, 'w') as f:
        f.write(text)
    os.replace(tmp, path)


# OKLab interpolation: even perceived steps, no muddy midpoints
def _lin(c): return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
def _gam(c): return 12.92 * c if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055


def to_lab(h):
    r, g, b = (_lin(int(h[i:i + 2], 16) / 255) for i in (1, 3, 5))
    l = (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b) ** (1 / 3)
    m = (0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b) ** (1 / 3)
    s = (0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b) ** (1 / 3)
    return (0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
            1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
            0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s)


def from_lab(L, a, b):
    l = (L + 0.3963377774 * a + 0.2158037573 * b) ** 3
    m = (L - 0.1055613458 * a - 0.0638541728 * b) ** 3
    s = (L - 0.0894841775 * a - 1.2914855480 * b) ** 3
    rgb = (4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
           -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
           -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s)
    return '#%02x%02x%02x' % tuple(int(round(max(0.0, min(1.0, _gam(max(0.0, c)))) * 255)) for c in rgb)


def seq(p):
    E = chr(27); ST = E + chr(92)
    s = ''.join(E + ']4;%d;%s' % (i, p['color%d' % i]) + ST for i in range(16))
    return s + E + ']10;' + p['foreground'] + ST + E + ']11;' + p['background'] + ST + E + ']12;' + p['cursor'] + ST


def to_ptys(text):
    for t in glob.glob('/dev/pts/[0-9]*'):
        try:
            fd = os.open(t, os.O_WRONLY | os.O_NOCTTY | os.O_NONBLOCK)
            try:
                os.write(fd, text.encode())
            finally:
                os.close(fd)
        except Exception:
            pass


def kitty_final():
    rt = os.environ.get('XDG_RUNTIME_DIR', '/run/user/%d' % os.getuid())
    for s in glob.glob(os.path.join(rt, 'kitty-socket-quickshell*')):
        try:
            subprocess.run(['kitty', '@', '--to', 'unix:' + s, 'set-colors', '-a', '-c', CONF],
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=3)
        except Exception:
            pass


new = read_conf()
if not all(k in new for k in KEYS):
    sys.exit(0)
os.makedirs(H, exist_ok=True)
token = '%d.%d' % (time.time_ns(), os.getpid())
lock = open(LOCK, 'a+')
fcntl.flock(lock, fcntl.LOCK_EX)
put(GEN, token)
old = read_shown()
fcntl.flock(lock, fcntl.LOCK_UN)

# Detach: double fork, no inherited stdout (the caller's output collector would wait for us)
if os.fork() > 0:
    sys.exit(0)
os.setsid()
if os.fork() > 0:
    os._exit(0)
nul = os.open(os.devnull, os.O_RDWR)
for fd in (0, 1, 2):
    os.dup2(nul, fd)


def step(p, final=False):
    # One write under the lock, only while this run is the newest one
    fcntl.flock(lock, fcntl.LOCK_EX)
    try:
        try:
            if open(GEN).read() != token:
                return False
        except Exception:
            return False
        to_ptys(seq(p))
        put(SHOWN, json.dumps(p))
        return True
    finally:
        fcntl.flock(lock, fcntl.LOCK_UN)


target = {k: new[k] for k in KEYS}
if old and ms > 0 and any(old[k] != target[k] for k in KEYS):
    labs = {k: (to_lab(old[k]), to_lab(target[k])) for k in KEYS}
    n = max(2, round(ms / 22))
    t0 = time.monotonic()
    for i in range(1, n):
        x = i / n
        e = x * x * (3 - 2 * x)   # smoothstep
        p = {k: from_lab(*(a + (b - a) * e for a, b in zip(*labs[k]))) for k in KEYS}
        if not step(p):
            os._exit(0)
        d = t0 + (i + 1) * ms / 1000 / n - time.monotonic()
        if d > 0:
            time.sleep(d)
if step(target, True):
    kitty_final()
os._exit(0)
