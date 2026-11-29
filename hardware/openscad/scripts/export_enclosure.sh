#!/usr/bin/env bash
# Rebuild the case print files in hardware/enclosure/ from enclosure.scad:
#   presence-enclosure-base.stl, presence-enclosure-cover.stl (skeleton coordinates)
#   presence-enclosure.3mf (OrcaSlicer project; meshes replaced, settings kept)
#   presence-enclosure.scad (single-file source for MakerWorld's Parametric Model Maker)
#   presence-wedge.stl (corner wedge, in print orientation) and presence-wedge.scad (MakerWorld)
set -euo pipefail

HERE="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$(cd "$HERE/../enclosure" && pwd)"
OPENSCAD="${OPENSCAD:-openscad}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

for part in base cover; do
    "$OPENSCAD" --backend=manifold -q -D "part=\"$part\"" \
        --export-format asciistl -o "$TMP/$part.stl" "$HERE/enclosure.scad"
    "$OPENSCAD" --backend=manifold -q -D "part=\"$part\"" \
        --export-format binstl -o "$OUT/presence-enclosure-$part.stl" "$HERE/enclosure.scad"
done
"$OPENSCAD" --backend=manifold -q -D 'part="print"' \
    --export-format binstl -o "$OUT/presence-wedge.stl" "$HERE/wedge.scad"
python3 -I "$HERE/scripts/flatten_scad.py" "$HERE/enclosure.scad" "$OUT/presence-enclosure.scad"
python3 -I "$HERE/scripts/flatten_scad.py" "$HERE/wedge.scad" "$OUT/presence-wedge.scad"
python3 "$HERE/scripts/update_3mf.py" "$OUT/presence-enclosure.3mf" "$TMP/base.stl" "$TMP/cover.stl"
echo "wrote $OUT/presence-enclosure-{base,cover}.stl, presence-enclosure.{3mf,scad}, presence-wedge.{stl,scad}"
