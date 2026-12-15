#!/usr/bin/env python3
"""Check quoted local QML imports in a checkout (not Qt module imports)."""
import re
import sys
from pathlib import Path

def missing_imports(path):
    for line in path.read_text(encoding="utf-8").splitlines():
        match = re.match(r'^\s*import\s+"([^"]+)"', line)
        if match and not match.group(1).startswith(("/", "qrc:", ":/", "http:", "https:")):
            if not (path.parent / match.group(1)).exists():
                yield match.group(1)

def main():
    failed = False
    for arg in sys.argv[1:]:
        path = Path(arg)
        for target in missing_imports(path):
            print(f"{path}: missing local import {target}", file=sys.stderr)
            failed = True
    return int(failed)

if __name__ == "__main__":
    raise SystemExit(main())
