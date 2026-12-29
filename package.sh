#!/bin/bash
# Run on macOS after bash build.sh.
set -euo pipefail
cd "$(dirname "$0")"
app=".build/回线.app"
codesign --verify --deep --strict "$app"
version=$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")
image="Retrace-$version-macOS-arm64.dmg"
stage=$(mktemp -d "$PWD/.build/volume.XXXXXX")
trap 'rm -rf "$stage"' EXIT
chmod 755 "$stage"
ditto --norsrc --noextattr "$app" "$stage/回线.app"
ln -s /Applications "$stage/Applications"
codesign --verify --deep --strict "$stage/回线.app"
hdiutil create -ov -srcfolder "$stage" -fs HFS+ -volname "Retrace $version" -format UDZO ".build/$image"
cd .build
hdiutil verify "$image"
shasum -a 256 "$image" > SHA256SUMS
shasum -a 256 -c SHA256SUMS
