#!/usr/bin/env bash
# Parse the changed QML files without loading Quickshell or altering the source.
set -euo pipefail
cd "$(dirname -- "$0")/.."
base=b9fe3bee4fad866274ae4bb770906cb20cd89abe
formatter="$(command -v qmlformat || command -v qmlformat6 || true)"
if [[ -z "$formatter" && -x /usr/lib/qt6/bin/qmlformat ]]; then
    formatter=/usr/lib/qt6/bin/qmlformat
fi
if [[ -z "$formatter" ]]; then
    echo "Qt 6 qmlformat not found" >&2
    exit 1
fi
git cat-file -e "$base^{commit}"
# The greeter ships from a separate, assembled configuration directory.
greeter_build="$(mktemp -d)"
trap 'rm -rf -- "$greeter_build"' EXIT
bash config/quickshell/greeter/build.sh "$greeter_build"
count=0
failed=0
while IFS= read -r -d '' path; do
    [[ "$path" == *.qml ]] || continue
    count=$((count+1))
    check_path="$path"
    if [[ "$path" == config/quickshell/greeter/*.qml ]]; then
        check_path="$greeter_build/${path##*/}"
    fi
    if ! python3 scripts/check-qml-imports.py "$check_path"; then failed=1; fi
    if ! "$formatter" "$check_path" >/dev/null; then
        echo "QML parsing failed: $path" >&2
        failed=1
    fi
done < <(git diff --name-only --diff-filter=ACMR -z "$base" HEAD -- config/quickshell preview)
echo "Parsed $count changed QML files."
exit "$failed"
