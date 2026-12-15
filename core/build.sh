#!/usr/bin/env bash
# Compile and test the native library locally. No installation or system changes.
set -euo pipefail
cd "$(dirname -- "$0")"
command -v cargo >/dev/null || { echo "Install Rust/Cargo in the test environment first." >&2; exit 1; }
cargo test --offline
cargo build --release --offline --target-dir "$PWD/target"
printf 'Native IPC library: %s\n' "$PWD/target/release/libpi_core.so"
echo "The library is available to scripts in this checkout. Set PI_CORE_LIB=off to disable it."
