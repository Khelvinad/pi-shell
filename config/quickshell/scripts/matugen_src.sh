#!/bin/bash
# matugen image SRC, or matugen color hex when SRC is a scene snapshot in QS_SCENE_SEEDS
SRC="$1"; shift
NAME=$(basename "$SRC")
for pair in $QS_SCENE_SEEDS; do
  [ "${pair%%=*}" = "$NAME" ] || continue
  ARGS=()
  while [ $# -gt 0 ]; do
    case "$1" in --source-color-index|--fallback-color) shift 2 ;; *) ARGS+=("$1"); shift ;; esac
  done
  exec matugen color hex "${pair#*=}" "${ARGS[@]}"
done
exec matugen image "$SRC" "$@"
