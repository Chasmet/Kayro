#!/usr/bin/env bash
# Keep the signed Godot template untouched outside this checkout.
set -euo pipefail
version=4.7.stable
template="$HOME/.local/share/godot/export_templates/$version"
test -f "$template/android_source.zip"
mkdir -p android/build
unzip -oq "$template/android_source.zip" -d android/build
printf '%s\n' "$version" > android/.build_version
touch android/.gdignore
test -f android/build/gradlew
mv android/build/gradlew android/build/gradlew.kayro
cat > android/build/gradlew <<'WRAPPER'
#!/usr/bin/env sh
set -eu
dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
root="$(CDPATH= cd -- "$dir/../.." && pwd)"
python3 "$root/tools/patch_tv_manifest.py" "$dir" "$root/play/tv/banner.png"
exec "$dir/gradlew.kayro" "$@"
WRAPPER
chmod +x android/build/gradlew android/build/gradlew.kayro
