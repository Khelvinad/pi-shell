#!/bin/bash
# xdg-open on a folder → Quickshell file explorer (Thunar when the shell isn't running)
ok() { local o; o="$(qs ipc call files "$@" 2>&1)" && [[ "$o" != *"not found"* ]]; }
[ $# -eq 0 ] && { ok toggle || exec thunar; exit 0; }
for a in "$@"; do
    p="$a"
    if [[ "$p" == file://* ]]; then p="$(python3 -c 'import sys,urllib.parse as u;print(u.unquote(u.urlparse(sys.argv[1]).path))' "$p")"; fi
    if [ -d "$p" ]; then ok open "$p" || exec thunar "$@"
    else ok reveal "$p" || exec thunar "$@"; fi
done
