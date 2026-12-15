#!/usr/bin/env bash
# Source/backend checks only. Never installs, starts a compositor or writes user configuration.
set -euo pipefail
cd "$(dirname -- "$0")/.."
export PYTHONDONTWRITEBYTECODE=1
python3 -m unittest discover -s tests -p 'test_*.py' -v
python3 - <<'PY'
import ast
from pathlib import Path
for root in ("config/hypr/scripts", "config/quickshell/scripts", "benchmarks", "tests"):
    for path in Path(root).rglob("*.py"):
        ast.parse(path.read_text(encoding="utf-8"), filename=str(path))
print("Python syntax checks passed.")
PY
if command -v cargo >/dev/null 2>&1; then
    cargo test --manifest-path core/Cargo.toml
    cargo build --release --offline --manifest-path core/Cargo.toml --target-dir "$PWD/core/target"
    PI_CORE_LIB="$PWD/core/target/release/libpi_core.so" PI_CORE_REQUIRE_NATIVE=1 python3 tests/test_alloy_native.py -v
else
    echo "Rust tests not run: cargo unavailable." >&2
    exit 1
fi
base=b9fe3bee4fad866274ae4bb770906cb20cd89abe
if git cat-file -e "$base^{commit}" 2>/dev/null; then
    git diff --exit-code "$base" -- \
        config/hypr/hyprland.lua \
        config/quickshell/WindowSwitcher.qml \
        config/quickshell/apps/WindowSwitcherApp.qml \
        config/quickshell/windowswitcher/
else
    echo "Protected-file check needs the original baseline commit in local git history." >&2
    exit 1
fi
node tests/test_alloy_rules.cjs
bash -n preview/run.sh
bash -n core/build.sh
bash -n scripts/check-alloy-qml.sh
echo "Backend and protected-file checks passed. QML runtime testing remains required."
