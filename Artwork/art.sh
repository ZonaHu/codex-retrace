#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/art/cache
cd .build/art
swiftc -O -parse-as-library -module-cache-path "$PWD/cache" ../../Artwork/Art.swift -o art
./art
mkdir -p Icon.iconset
for s in 16 32 128 256 512; do
  sips -z $s $s Mark.png --out "Icon.iconset/icon_${s}x${s}.png" >/dev/null
  sips -z $((s*2)) $((s*2)) Mark.png --out "Icon.iconset/icon_${s}x${s}@2x.png" >/dev/null
done
python3 ../../Artwork/icon.py
cp Icon.icns Mark.png Coast.png ../../Resources/
