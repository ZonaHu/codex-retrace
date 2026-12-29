#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p .build/cache
swiftc -target arm64-apple-macosx14.0 -module-cache-path "$PWD/.build/cache" \
  Sources/Language.swift Sources/Library.swift Sources/Activity.swift Sources/Patch.swift Sources/DiskReview.swift Sources/Review.swift Tests/ReviewTests.swift Sources/Readers.swift Sources/Resume.swift Sources/Model.swift Tests/ActivityTests.swift Tests/ResumeTests.swift Tests/LibraryTests.swift -o .build/LibraryTests
for language in en zh-Hans; do
  echo "Testing $language"
  CODEX_HOME="$PWD/.build/unused" .build/LibraryTests -RetraceLanguage "$language"
done
