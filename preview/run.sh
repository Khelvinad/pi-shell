#!/usr/bin/env bash
set -euo pipefail
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
for executable in qml6 qml; do
    if command -v "$executable" >/dev/null 2>&1; then
        exec "$executable" "$here/AlloyPreview.qml"
    fi
done
if [[ -x /usr/lib/qt6/bin/qml ]]; then
    exec /usr/lib/qt6/bin/qml "$here/AlloyPreview.qml"
fi
echo "Qt 6 qml runner not found; install Qt 6 declarative tools in a test environment." >&2
exit 1
