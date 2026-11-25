#!/usr/bin/env python3
"""Drives `passwd` for the current user through a pty. Reads {"current","new"} JSON on stdin,
prints one JSON line: {"ok": bool, "error": "auth|weak|other", "msg": "..."}."""
import json, os, pty, re, select, signal, sys, termios, time

def run(cur, new):
    pid, fd = pty.fork()
    if pid == 0:
        attrs = termios.tcgetattr(0)
        attrs[3] &= ~termios.ECHO
        termios.tcsetattr(0, termios.TCSANOW, attrs)
        env = dict(os.environ, LC_ALL="C", LANG="C")
        os.execvpe("passwd", ["passwd"], env)
    out, mark, answered, deadline = "", 0, {"cur": 0, "new": 0, "re": 0}, time.time() + 20
    while time.time() < deadline:
        r, _, _ = select.select([fd], [], [], 0.5)
        if not r:
            if os.waitpid(pid, os.WNOHANG)[0]: break
            continue
        try: chunk = os.read(fd, 1024).decode(errors="replace")
        except OSError: break
        if not chunk: break
        out += chunk
        tail = out[mark:].rstrip().lower()
        if re.search(r"(current|\(current\) unix) password:$", tail):
            answered["cur"] += 1; mark = len(out); os.write(fd, (cur + "\n").encode())
        elif re.search(r"retype new password:$", tail):
            answered["re"] += 1; mark = len(out); os.write(fd, (new + "\n").encode())
        elif re.search(r"new password:$", tail):
            answered["new"] += 1; mark = len(out)
            if answered["new"] > 1:   # re-prompted: the previous one was rejected
                os.kill(pid, signal.SIGTERM); break
            os.write(fd, (new + "\n").encode())
    try: _, status = os.waitpid(pid, 0)
    except ChildProcessError: status = 1
    secrets = {cur.strip(), new.strip()}
    lines = [l.strip() for l in out.replace("\r", "").split("\n") if l.strip() and l.strip() not in secrets]
    msgs = [l for l in lines if not re.search(r"password:$", l.lower()) and not l.lower().startswith("changing password")]
    ok = os.WIFEXITED(status) and os.WEXITSTATUS(status) == 0 and any("success" in l.lower() for l in lines)
    if ok: return {"ok": True}
    text = " ".join(msgs)
    low = text.lower()
    if answered["new"] > 1 or "bad password" in low or "longer password" in low or "too similar" in low or "palindrome" in low or "too simple" in low:
        err = "weak"
    elif "authentication token manipulation" in low or "authentication failure" in low or answered["new"] == 0:
        err = "auth"
    else:
        err = "other"
    pmsgs = [re.sub(r"^passwd:\s*", "", l) for l in msgs if l.startswith("passwd:")]
    msg = pmsgs[0] if pmsgs else (msgs[-1] if msgs else "")
    for l in msgs:
        if "bad password" in l.lower() or "longer password" in l.lower(): msg = re.sub(r"^BAD PASSWORD:\s*", "", l)
    return {"ok": False, "error": err, "msg": msg}

if __name__ == "__main__":
    try: req = json.loads(sys.stdin.readline())
    except Exception: print(json.dumps({"ok": False, "error": "other", "msg": "bad request"})); sys.exit(0)
    print(json.dumps(run(str(req.get("current", "")), str(req.get("new", "")))), flush=True)
