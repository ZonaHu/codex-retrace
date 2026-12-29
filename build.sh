#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mode=${1:-release}
flags=(-O)
case "$mode" in
  release) name="回线" ;;
  preview) name="RetracePreview"; flags=(-D QA Tests/Preview.swift) ;;
  *) echo "Usage: bash build.sh [release|preview]" >&2; exit 2 ;;
esac

mkdir -p .build/cache
out=".build/$name.app"
mkdir -p "$out/Contents/MacOS" "$out/Contents/Resources"
cp Resources/{Coast.png,Mark.png,Icon.icns} "$out/Contents/Resources/"
cp -R Resources/*.lproj "$out/Contents/Resources/"
cp Resources/Info.plist "$out/Contents/"
if [[ "$mode" == preview ]]; then
  plutil -replace CFBundleIdentifier -string local.retrace.preview "$out/Contents/Info.plist"
fi
swiftc -j 4 -target arm64-apple-macosx14.0 -module-cache-path "$PWD/.build/cache" \
  "${flags[@]}" Sources/*.swift -o "$out/Contents/MacOS/Retrace"
codesign --force --sign - "$out"
codesign --verify --deep --strict "$out"
echo "Built $out"
