#!/bin/sh
set -eu
for archive in assets/characters/bosses/*.zip; do
    target="${archive%.zip}.glb"
    unzip -p "$archive" "$(basename "$target")" > "$target.tmp"
    test "$(head -c 4 "$target.tmp")" = glTF
    mv "$target.tmp" "$target"
done
