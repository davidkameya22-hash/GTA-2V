#!/usr/bin/env bash
# Usage: ci/install_godot.sh <editor-archive> <template files...>
# Downloads the official Godot build, verifies SHA-512 and installs export templates.
set -euo pipefail
VERSION="${GODOT_VERSION:-4.8}"
BASE="https://github.com/godotengine/godot-builds/releases/download/${VERSION}-stable"
EDITOR_ZIP="$1"; shift
DL="$HOME/godot-dl"
mkdir -p "$DL"
cd "$DL"

TPZ="Godot_v${VERSION}-stable_export_templates.tpz"
curl -fsSL --retry 3 -o SHA512-SUMS.txt "$BASE/SHA512-SUMS.txt"
for f in "$EDITOR_ZIP" "$TPZ"; do
  [ -f "$f" ] || curl -fL --retry 3 -o "$f" "$BASE/$f"
  grep -E "  ${f}\$" SHA512-SUMS.txt | sha512sum -c - || { echo "::error::Checksum mismatch for $f"; exit 1; }
done
unzip -oq "$EDITOR_ZIP" -d editor

if [ -n "${APPDATA:-}" ]; then
  TEMPLATES="$(cygpath -u "$APPDATA")/Godot/export_templates/${VERSION}.stable"
else
  TEMPLATES="$HOME/.local/share/godot/export_templates/${VERSION}.stable"
fi
mkdir -p "$TEMPLATES"
for t in "$@" version.txt; do
  unzip -oqj "$TPZ" "templates/$t" -d "$TEMPLATES" || { echo "::error::Template $t not found"; exit 1; }
done
ls -l "$TEMPLATES"
