#!/usr/bin/env python3
"""Lists human accounts as JSON: name, real name, uid, admin (wheel/sudo member), self, logged in, avatar (+ mtime as rev)."""
import grp, json, os, pwd, subprocess

GREETER_USERS = "/var/lib/iridium-greeter/users"
ADMIN_GROUPS = [g for g in ("wheel", "sudo") if any(x.gr_name == g for x in grp.getgrall())]

def logged_in():
    try:
        out = subprocess.run(["loginctl", "list-users", "--no-legend"], capture_output=True, text=True, timeout=3).stdout
        return {l.split()[1] for l in out.splitlines() if len(l.split()) > 1}
    except Exception:
        return set()

def avatar(p):
    # ~/.face when readable (own account / open home), else the copy every account exports for the greeter
    for f in (os.path.join(p.pw_dir, ".face"), os.path.join(GREETER_USERS, p.pw_name, "avatar")):
        if os.access(f, os.R_OK):
            try: return f, int(os.stat(f).st_mtime)
            except OSError: pass
    return "", 0

def main():
    me, online, users = pwd.getpwuid(os.getuid()).pw_name, logged_in(), []
    admins = set()
    for g in ADMIN_GROUPS:
        admins.update(grp.getgrnam(g).gr_mem)
    for p in sorted(pwd.getpwall(), key=lambda p: p.pw_uid):
        if not (1000 <= p.pw_uid < 60000) or p.pw_shell.endswith(("nologin", "false")):
            continue
        primary = grp.getgrgid(p.pw_gid).gr_name if p.pw_gid else ""
        av, rev = avatar(p)
        users.append({"name": p.pw_name, "real": p.pw_gecos.split(",")[0], "uid": p.pw_uid,
                      "admin": p.pw_name in admins or primary in ADMIN_GROUPS, "self": p.pw_name == me,
                      "online": p.pw_name in online, "avatar": av, "avatarRev": rev})
    print(json.dumps({"adminGroup": ADMIN_GROUPS[0] if ADMIN_GROUPS else "", "users": users}), flush=True)

main()
