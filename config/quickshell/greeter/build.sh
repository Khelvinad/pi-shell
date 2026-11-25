#!/usr/bin/env bash
# Builds the greeter tree (QML + copies of ../ui, ../theme, ../i18n). Usage: build.sh <dest>
set -euo pipefail
src="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
dest="${1:?usage: build.sh <dest>}"
mkdir -p "$dest"
rm -rf "$dest/ui" "$dest/theme" "$dest/i18n"
cp -r "$src/../ui" "$src/../theme" "$src/../i18n" "$dest/"
cp "$src"/*.qml "$src/hyprland.lua" "$dest/"
find "$dest" -name '*.md' -delete
