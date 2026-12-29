#!/bin/bash
# A first install from a local source checkout. Never overwrite an existing app.
set -euo pipefail
cd "$(dirname "$0")"
if [[ "$(uname -m)" != arm64 || "$(sw_vers -productVersion | cut -d. -f1)" -lt 14 ]]; then
  echo "Retrace requires macOS 14+ on Apple Silicon. Use a native Terminal." >&2
  exit 1
fi
if ! xcrun --find swiftc >/dev/null 2>&1; then
  echo "Install the Xcode Command Line Tools first (xcode-select --install)." >&2
  exit 1
fi
bash build.sh
app=回线.app
for previous in "/Applications/$app" "$HOME/Applications/$app"; do
  if [[ -e "$previous" || -L "$previous" ]]; then
    echo "Existing app at $previous. Quit it and drag the selected build there to replace it."
    open -R ".build/$app"
    exit 0
  fi
done
destination=/Applications
if [[ ! -w "$destination" ]]; then
  destination="$HOME/Applications"
  mkdir -p "$destination"
fi
stage=$(mktemp -d "$destination/.retrace.XXXXXX")
trap 'rm -rf "$stage"' EXIT
ditto ".build/$app" "$stage/$app"
codesign --verify --deep --strict "$stage/$app"
mv -n "$stage/$app" "$destination/"
if [[ -e "$stage/$app" ]]; then
  echo "Install location changed. No existing app was replaced." >&2
  exit 1
fi
echo "Installed $destination/$app"
open "$destination/$app"
