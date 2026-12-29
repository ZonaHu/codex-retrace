#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p .build/cache
swiftc -target arm64-apple-macosx14.0 -module-cache-path "$PWD/.build/cache" \
  Sources/Library.swift Sources/Activity.swift Sources/Patch.swift Sources/DiskReview.swift Sources/Review.swift Tests/ReviewTests.swift Sources/Readers.swift Sources/Model.swift Tests/ActivityTests.swift Tests/LibraryTests.swift -o .build/LibraryTests
CODEX_HOME="$PWD/.build/unused" .build/LibraryTests
